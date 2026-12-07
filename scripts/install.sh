#!/usr/bin/env bash
#
# install.sh - cài NixOS cho máy mới từ cấu hình nixbox.
#
# Chạy trong NixOS live USB, bằng root, ở chế độ UEFI:
#
#   sudo -i
#   bash install.sh [--repo URL] [--branch NHÁNH] [--host TÊN] [--dry-run]
#
# Script hỏi các thông tin cần thiết (host, ổ đĩa, chế độ cài, tài khoản, SSH key)
# và kiểm tra từng chỗ quan trọng trước khi làm bước không thể hoàn tác.
# Script KHÔNG commit và KHÔNG push gì cả. Mọi thay đổi (hardware-configuration.nix,
# dòng disko device) chỉ nằm trong bản repo cục bộ để bạn tự xem, commit sau.
#
# Hỗ trợ: host x86_64 dùng module disko-btrfs (ws, ms, ...).
# Không hỗ trợ: trudy (cài từ xa, docs/install.md mục A) và pi (ảnh SD, mục D).

set -Eeuo pipefail

# ------------------------------------------------------------------ cấu hình
REPO_URL="${NIXBOX_REPO:-https://github.com/Caeluna/nixbox.git}"
BRANCH="${NIXBOX_BRANCH:-neo}"
HOST_ARG=""
DRY_RUN=0
MNT=/mnt
MIN_DISK_GIB=20
WARN_DISK_GIB=40
MIN_FREE_GIB=15

# Cachix của noctalia/umbriel, khớp với docs/install.md
EXTRA_SUBSTITUTERS="auto?trusted=1 https://noctalia.cachix.org https://umbriel.cachix.org"
EXTRA_TRUSTED_KEYS="noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4= umbriel.cachix.org-1:JfNq/2yg2S6D6z4Z2dVSZrZlDPQTKtexB6GAVLD98nw="

# ------------------------------------------------------------------ trạng thái
REPO_DIR=""
HOST=""
MODE=""            # fresh | keep | resume
DISK_REAL=""       # /dev/nvme0n1 ...
DISK_ID=""         # /dev/disk/by-id/... (giá trị ghi vào cấu hình)
USERNAME=""
WORK=""
TOPDIR=""
SWAPFILE=""
ONDISK_TMP=0
DISK_TOUCHED=0
LOCAL_SYSTEM=""
DRV=""
SYSTEM=""
KEEP_ROOTDEV=""
KEY_STATUS="chưa xử lý"
MISSING_SUBVOLS=()

# ------------------------------------------------------------------ giao diện
if [[ -t 1 ]]; then
  C_RED=$'\e[31m'; C_GRN=$'\e[32m'; C_YEL=$'\e[33m'; C_BLD=$'\e[1m'; C_OFF=$'\e[0m'
else
  C_RED=""; C_GRN=""; C_YEL=""; C_BLD=""; C_OFF=""
fi

info() { printf '\n%s==>%s %s\n' "$C_BLD" "$C_OFF" "$*"; }
ok()   { printf '%s  ok%s  %s\n' "$C_GRN" "$C_OFF" "$*"; }
warn() { printf '%s  !!%s  %s\n' "$C_YEL" "$C_OFF" "$*" >&2; }
die()  { printf '%sLỖI:%s %s\n' "$C_RED" "$C_OFF" "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
Cách dùng: install.sh [tuỳ chọn]

  --repo URL      repo nixbox (mặc định https://github.com/Caeluna/nixbox.git)
  --branch NAME   nhánh (mặc định neo)
  --host NAME     chọn sẵn host, bỏ qua câu hỏi chọn host
  -n, --dry-run   chạy mọi bước kiểm tra rồi dừng, không đụng vào ổ đĩa
  -h, --help      hiện trợ giúp

Biến môi trường: NIXBOX_REPO, NIXBOX_BRANCH.
EOF
}

while (($#)); do
  case $1 in
    --repo)
      [[ $# -ge 2 ]] || die "--repo cần một giá trị"
      REPO_URL=$2; shift 2 ;;
    --branch)
      [[ $# -ge 2 ]] || die "--branch cần một giá trị"
      BRANCH=$2; shift 2 ;;
    --host)
      [[ $# -ge 2 ]] || die "--host cần một giá trị"
      HOST_ARG=$2; shift 2 ;;
    -n|--dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "Tham số không hợp lệ: $1 (xem --help)" ;;
  esac
done

# ------------------------------------------------------------------ hỏi đáp
ask() { # ask BIẾN "câu hỏi" [mặc định]
  local __var=$1 __q=$2 __def=${3-} __ans=""
  while true; do
    if [[ -n $__def ]]; then
      read -r -p "$__q [$__def]: " __ans </dev/tty || die "Không đọc được từ terminal."
      __ans=${__ans:-$__def}
    else
      read -r -p "$__q: " __ans </dev/tty || die "Không đọc được từ terminal."
    fi
    if [[ -n $__ans ]]; then break; fi
    warn "Không được để trống."
  done
  printf -v "$__var" '%s' "$__ans"
}

confirm() { # confirm "câu hỏi" y|n  -> 0 nếu đồng ý
  local q=$1 def=${2:-n} ans hint
  if [[ $def == y ]]; then hint="Y/n"; else hint="y/N"; fi
  while true; do
    read -r -p "$q [$hint]: " ans </dev/tty || die "Không đọc được từ terminal."
    ans=${ans:-$def}
    case ${ans,,} in
      y|yes|c|co|có) return 0 ;;
      n|no|k|khong|không) return 1 ;;
      *) warn "Trả lời y hoặc n." ;;
    esac
  done
}

confirm_typed() { # confirm_typed "lời nhắc" "chuỗi phải gõ đúng"
  local ans
  read -r -p "$1 " ans </dev/tty || die "Không đọc được từ terminal."
  [[ $ans == "$2" ]]
}

choose() { # choose BIẾN "tiêu đề" mục1 mục2 ...  -> BIẾN = chỉ số (từ 0)
  local __var=$1 title=$2 n i
  shift 2
  local items=("$@")
  printf '\n%s\n' "$title"
  for i in "${!items[@]}"; do
    printf '  %d) %s\n' "$((i + 1))" "${items[$i]}"
  done
  while true; do
    read -r -p "Chọn [1-${#items[@]}]: " n </dev/tty || die "Không đọc được từ terminal."
    if [[ $n =~ ^[0-9]+$ ]] && ((n >= 1 && n <= ${#items[@]})); then
      printf -v "$__var" '%s' "$((n - 1))"
      return 0
    fi
    warn "Lựa chọn không hợp lệ."
  done
}

# ------------------------------------------------------------------ dọn dẹp
cleanup() {
  local rc=$?
  set +e
  if [[ -n $SWAPFILE ]]; then
    swapoff "$SWAPFILE" 2>/dev/null
    rm -f "$SWAPFILE"
    SWAPFILE=""
  fi
  if [[ -n $TOPDIR ]]; then
    if mountpoint -q "$TOPDIR"; then
      umount "$TOPDIR" || warn "Không umount được $TOPDIR, hãy tự umount."
    fi
    rmdir "$TOPDIR" 2>/dev/null   # rmdir: không bao giờ xoá được thư mục còn mount/có dữ liệu
  fi
  if ((ONDISK_TMP)) && [[ -d $MNT/install-tmp ]]; then
    rm -rf --one-file-system "$MNT/install-tmp"
  fi
  if [[ -n $WORK ]]; then
    rm -rf --one-file-system "$WORK"
  fi
  if ((rc != 0 && DISK_TOUCHED)); then
    printf '\n%sĐĩa đã bị thay đổi.%s Có thể chạy lại script, chọn chế độ 3 (tiếp tục) để bỏ qua bước phân vùng.\n' "$C_YEL" "$C_OFF" >&2
  fi
  exit "$rc"
}
trap cleanup EXIT
trap 'printf "%sLỖI:%s lệnh thất bại ở dòng %s. Xem thông báo phía trên.\n" "$C_RED" "$C_OFF" "$LINENO" >&2' ERR

# ------------------------------------------------------------------ tiện ích
gitc() {
  if command -v git >/dev/null 2>&1; then
    command git "$@"
  else
    nix shell nixpkgs#git -c git "$@"
  fi
}

# neval <thuộc tính của nixosConfigurations.HOST> [cờ cho nix eval...]
neval() {
  local attr=$1 err
  shift
  err="$WORK/eval.err"
  if ! nix eval "$@" ".#nixosConfigurations.${HOST}.${attr}" 2>"$err"; then
    sed 's/^/    /' "$err" >&2
    return 1
  fi
}

disk_info() { lsblk -o NAME,SIZE,TYPE,MODEL,SERIAL,TRAN,FSTYPE,PARTLABEL,MOUNTPOINTS "$1"; }

# Các điểm mount nằm trên ổ $1 (kể cả phân vùng)
disk_mountpoints() {
  local dev
  while IFS= read -r dev; do
    findmnt -rn -S "$dev" -o TARGET || true
  done < <(lsblk -nrpo NAME "$1")
}

# Đường dẫn ổn định /dev/disk/by-id/... của ổ thật $1
stable_id_path() {
  local real=$1 p best="" any=""
  for p in /dev/disk/by-id/*; do
    [[ -e $p ]] || continue
    [[ $p == *-part[0-9]* ]] && continue
    [[ $(readlink -f "$p") == "$real" ]] || continue
    if [[ -z $any ]]; then any=$p; fi
    if [[ -z $best && $p != */wwn-* && $p != */nvme-eui.* && $p != */nvme-nvme.* ]]; then
      best=$p
    fi
  done
  printf '%s' "${best:-${any:-$real}}"
}

unmount_mnt() {
  local s
  while read -r s; do
    if [[ $s == "$MNT"/* ]]; then swapoff "$s" || true; fi
  done < <(swapon --noheadings --raw --show=NAME 2>/dev/null || true)
  umount -R "$MNT" || die "Không umount được $MNT (còn tiến trình đang dùng?)."
}

# ------------------------------------------------------------------ bước 0
preflight() {
  info "Bước 0/9: kiểm tra môi trường"
  [[ $EUID -eq 0 ]] || die "Cần chạy bằng root (sudo -i)."
  { : </dev/tty; } 2>/dev/null || die "Không có terminal để hỏi. Chạy script trực tiếp trong một terminal."
  [[ -d /sys/firmware/efi ]] || die "Máy không boot bằng UEFI. Cấu hình này dùng systemd-boot nên cần UEFI."

  local c
  for c in nix nixos-install nixos-enter nixos-generate-config lsblk findmnt mount blkid curl; do
    command -v "$c" >/dev/null 2>&1 || die "Thiếu lệnh '$c'. Hãy chạy script trong NixOS installer."
  done

  case $(uname -m) in
    x86_64) LOCAL_SYSTEM=x86_64-linux ;;
    aarch64) LOCAL_SYSTEM=aarch64-linux ;;
    *) die "Kiến trúc $(uname -m) không được hỗ trợ." ;;
  esac

  local u
  for u in https://github.com https://cache.nixos.org/nix-cache-info; do
    curl -fsS -o /dev/null --max-time 15 "$u" \
      || die "Không kết nối được tới $u. Hãy kết nối mạng (nmtui hoặc wpa_supplicant) rồi chạy lại."
  done

  export NIX_CONFIG=$'experimental-features = nix-command flakes'
  WORK=$(mktemp -d)
  ok "root, UEFI, mạng, công cụ NixOS: đủ"
}

# ------------------------------------------------------------------ bước 1
step_repo() {
  info "Bước 1/9: lấy cấu hình nixbox"
  local here=""
  here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." 2>/dev/null && pwd) || here=""

  if [[ -n $here && -f $here/flake.nix && -d $here/hosts ]]; then
    if confirm "Script đang nằm trong một bản nixbox tại $here. Dùng bản này?" y; then
      REPO_DIR=$here
    fi
  fi

  if [[ -z $REPO_DIR ]]; then
    local dir idx
    ask REPO_URL "Địa chỉ repo" "$REPO_URL"
    ask BRANCH "Nhánh" "$BRANCH"
    ask dir "Thư mục để clone" "${HOME:-/root}/nixbox"

    if [[ -e $dir ]]; then
      [[ -d $dir/.git && -f $dir/flake.nix ]] \
        || die "$dir đã tồn tại và không phải một bản nixbox. Chọn thư mục khác."
      choose idx "$dir đã có một bản nixbox:" \
        "Dùng lại (giữ nguyên thay đổi cục bộ)" \
        "Xoá và clone lại" \
        "Thoát"
      case $idx in
        0) ;;
        1) rm -rf --one-file-system "$dir"
           gitc clone --branch "$BRANCH" "$REPO_URL" "$dir" ;;
        2) exit 0 ;;
      esac
    else
      gitc clone --branch "$BRANCH" "$REPO_URL" "$dir" \
        || die "Clone thất bại. Kiểm tra địa chỉ repo và nhánh '$BRANCH'."
    fi
    REPO_DIR=$dir
  fi

  cd "$REPO_DIR"
  [[ -f flake.nix && -d hosts ]] || die "$REPO_DIR không giống một bản nixbox (thiếu flake.nix hoặc hosts/)."

  local cur_branch commit dirty
  cur_branch=$(gitc rev-parse --abbrev-ref HEAD)
  commit=$(gitc rev-parse --short HEAD)
  dirty=$(gitc status --porcelain | wc -l)
  ok "repo: $REPO_DIR, nhánh $cur_branch, commit $commit, $dirty thay đổi chưa commit"
  if [[ $cur_branch != "$BRANCH" ]]; then
    warn "Đang ở nhánh '$cur_branch', nhưng nhánh mong muốn là '$BRANCH'."
    confirm "Vẫn tiếp tục với nhánh '$cur_branch'?" n || die "Dừng. Chuyển sang nhánh '$BRANCH' rồi chạy lại."
  fi
}

# ------------------------------------------------------------------ bước 2
step_host() {
  info "Bước 2/9: chọn host"
  local -a names=() labels=() flagged=()
  local d n
  for d in hosts/*/; do
    n=${d#hosts/}; n=${n%/}
    [[ -f hosts/$n/configuration.nix ]] || continue
    names+=("$n")
    if grep -q 'disko-btrfs' "hosts/$n/configuration.nix"; then
      labels+=("$n"); flagged+=(0)
    else
      labels+=("$n  (không dùng disko-btrfs: không cài được bằng script này)"); flagged+=(1)
    fi
  done
  ((${#names[@]} > 0)) || die "Không thấy host nào trong hosts/."

  local idx=-1 i
  if [[ -n $HOST_ARG ]]; then
    for i in "${!names[@]}"; do
      if [[ ${names[$i]} == "$HOST_ARG" ]]; then idx=$i; fi
    done
    ((idx >= 0)) || die "Không có host '$HOST_ARG' trong hosts/ (có: ${names[*]})."
  else
    choose idx "Cài máy này theo host nào?" "${labels[@]}"
  fi
  HOST=${names[$idx]}

  if [[ ${flagged[$idx]} == 1 ]]; then
    die "Host '$HOST' không dùng disko-btrfs. Xem docs/install.md: trudy (mục A, cài từ xa), pi (mục D, ảnh SD)."
  fi

  info "Kiểm tra host '$HOST' (lần đầu có thể mất vài phút để tải các input của flake)"
  local sys
  sys=$(neval config.nixpkgs.hostPlatform.system --raw) \
    || die "Không đọc được cấu hình host '$HOST'. Nếu vừa thêm file mới, nhớ 'git add'."
  if [[ $sys != "$LOCAL_SYSTEM" ]]; then
    die "Host '$HOST' là $sys nhưng máy hiện tại là $LOCAL_SYSTEM. Không thể cài trực tiếp (xem docs/install.md mục A/D)."
  fi
  ok "host $HOST ($sys) dùng disko-btrfs"
}

# ------------------------------------------------------------------ bước 3
step_mode() {
  info "Bước 3/9: chọn chế độ cài"
  local idx
  choose idx "Bạn muốn làm gì?" \
    "Cài mới: XOÁ TOÀN BỘ ổ đích, phân vùng lại (disko destroy,format,mount)" \
    "Cài lại, giữ dữ liệu: giữ ESP, @home, @vms, @swap; tạo lại @ và @nix (disko mount)" \
    "Tiếp tục: ổ đã phân vùng và mount sẵn ở $MNT (sau một lần chạy bị lỗi), chỉ build và cài"
  case $idx in
    0) MODE=fresh ;;
    1) MODE=keep ;;
    2) MODE=resume ;;
  esac
}

# ------------------------------------------------------------------ bước 4
pick_disk() { # đặt DISK_REAL
  local -a devs=() labels=()
  local d
  while IFS= read -r d; do
    [[ $d == /dev/zram* ]] && continue
    devs+=("$d")
    labels+=("$d  $(lsblk -dno SIZE,MODEL,TRAN "$d" | tr -s ' ')")
  done < <(lsblk -dpno NAME,TYPE | awk '$2=="disk"{print $1}')
  ((${#devs[@]} > 0)) || die "Không thấy ổ đĩa nào."

  local idx
  choose idx "Các ổ đĩa trên máy này:" "${labels[@]}"
  DISK_REAL=${devs[$idx]}
}

set_disk_in_config() { # $1 = đường dẫn mới ghi vào hosts/HOST/configuration.nix
  local f="hosts/$HOST/configuration.nix" new=$1 back
  grep -Eq 'disko\.devices\.disk\.main\.device[[:space:]]*=[[:space:]]*"[^"]*"' "$f" \
    || die "Không tìm thấy dòng disko.devices.disk.main.device trong $f để tự sửa. Hãy sửa tay thành \"$new\" rồi chạy lại."
  sed -i -E "s#(disko\.devices\.disk\.main\.device[[:space:]]*=[[:space:]]*)\"[^\"]*\"#\1\"${new}\"#" "$f"
  back=$(neval config.disko.devices.disk.main.device --raw) || die "Không đánh giá lại được cấu hình sau khi sửa."
  [[ $back == "$new" ]] || die "Sau khi sửa, cấu hình trả về '$back' thay vì '$new'."
  ok "đã ghi $new vào $f (chỉ trong bản repo cục bộ)"
}

check_disk() {
  [[ -b $DISK_REAL ]] || die "$DISK_REAL không phải block device."
  [[ $(lsblk -dno TYPE "$DISK_REAL") == disk ]] \
    || die "$DISK_REAL không phải ổ đĩa nguyên. Chọn cả ổ, không chọn phân vùng."

  local bytes gib mps outside is_rm tran
  bytes=$(lsblk -bdno SIZE "$DISK_REAL")
  gib=$((bytes / 1024 / 1024 / 1024))
  ((gib >= MIN_DISK_GIB)) || die "Ổ chỉ có ${gib} GiB, cần ít nhất ${MIN_DISK_GIB} GiB."
  if ((gib < WARN_DISK_GIB)); then
    warn "Ổ chỉ có ${gib} GiB: build có thể hết chỗ."
  fi

  is_rm=$(lsblk -dno RM "$DISK_REAL" | tr -d ' ')
  tran=$(lsblk -dno TRAN "$DISK_REAL" | tr -d ' ')
  if [[ $is_rm == 1 || $tran == usb ]]; then
    warn "$DISK_REAL là ổ gắn ngoài/USB. Chắc chắn đây không phải USB cài đặt?"
    confirm "Vẫn dùng ổ này?" n || die "Dừng theo yêu cầu."
  fi

  mps=$(disk_mountpoints "$DISK_REAL" | sort -u)
  if [[ $MODE == resume ]]; then
    outside=$(grep -vE "^${MNT}(/|\$)" <<<"$mps" || true)
    [[ -z $outside ]] || die "Ổ có phân vùng đang mount ngoài $MNT:"$'\n'"$outside"
  elif [[ -n $mps ]]; then
    if grep -qE "^${MNT}(/|\$)" <<<"$mps"; then
      warn "Ổ này đang mount ở $MNT (có thể từ lần chạy trước)."
      confirm "Umount $MNT (kèm swapoff) để làm lại từ đầu?" y || die "Dừng theo yêu cầu."
      unmount_mnt
      mps=$(disk_mountpoints "$DISK_REAL" | sort -u)
    fi
    [[ -z $mps ]] || die "Ổ đang được dùng, các điểm mount:"$'\n'"$mps"$'\n'"(Nếu có /iso hay /nix/.ro-store thì đây là USB cài đặt: chọn ổ khác.)"
  fi
  ok "$DISK_REAL: ${gib} GiB, không bị dùng ngoài ý muốn"
}

check_resume() {
  local m src parent
  for m in "" /boot /home /nix; do
    mountpoint -q "$MNT$m" || die "$MNT$m chưa được mount. Chọn chế độ 1 hoặc 2 để phân vùng/mount lại."
  done
  src=$(findmnt -no SOURCE "$MNT")
  src=${src%%\[*}
  parent=$(lsblk -no PKNAME "$src" | head -n1)
  [[ $parent == "$(basename "$DISK_REAL")" ]] \
    || die "$MNT đang mount từ /dev/$parent, không phải $DISK_REAL."
  ok "$MNT đã mount đúng trên $DISK_REAL"
}

# Chế độ 'keep': kiểm tra chỉ-đọc, chưa sửa gì
keep_check() {
  local lbl=/dev/disk/by-partlabel esp rootdev parent fstype
  rootdev=$(readlink -f "$lbl/disk-main-root" 2>/dev/null || true)
  esp=$(readlink -f "$lbl/disk-main-ESP" 2>/dev/null || true)
  [[ -b $rootdev && -b $esp ]] \
    || die "Không thấy $lbl/disk-main-root hoặc disk-main-ESP: ổ này chưa được cài bằng disko-btrfs nên không thể giữ dữ liệu. Chọn chế độ 1 nếu muốn xoá ổ."

  parent=$(lsblk -no PKNAME "$rootdev" | head -n1)
  [[ $parent == "$(basename "$DISK_REAL")" ]] \
    || die "Phân vùng disk-main-root nằm trên /dev/$parent, không phải $DISK_REAL. Dừng để tránh nhầm ổ."
  parent=$(lsblk -no PKNAME "$esp" | head -n1)
  [[ $parent == "$(basename "$DISK_REAL")" ]] \
    || die "Phân vùng disk-main-ESP nằm trên /dev/$parent, không phải $DISK_REAL."
  fstype=$(blkid -s TYPE -o value "$rootdev" || true)
  [[ $fstype == btrfs ]] || die "$rootdev có filesystem '$fstype', cần btrfs."
  KEEP_ROOTDEV=$rootdev

  TOPDIR=$(mktemp -d)
  mount -o ro,subvolid=5 "$KEEP_ROOTDEV" "$TOPDIR"
  local existing
  existing=$(btrfs subvolume list "$TOPDIR" | awk '{print $NF}' | grep -v '/' || true)
  umount "$TOPDIR"

  local declared s
  declared=$(neval config.disko.devices.disk.main.content.partitions.root.content.subvolumes \
    --raw --apply 'x: builtins.concatStringsSep "\n" (builtins.attrNames x)') \
    || die "Không đọc được danh sách subvolume từ cấu hình."

  grep -qx '@home' <<<"$existing" \
    || die "Không có subvolume @home trên ổ: không có dữ liệu để giữ. Chọn chế độ 1."

  MISSING_SUBVOLS=()
  while IFS= read -r s; do
    [[ -n $s ]] || continue
    [[ $s == @* ]] || die "Tên subvolume lạ: '$s'."
    if [[ $s == @ || $s == @nix ]]; then continue; fi
    if ! grep -qx -- "$s" <<<"$existing"; then MISSING_SUBVOLS+=("$s"); fi
  done <<<"$declared"

  printf '  Subvolume hiện có : %s\n' "$(tr '\n' ' ' <<<"$existing")"
  printf '  Cấu hình khai báo : %s\n' "$(tr '\n' ' ' <<<"$declared")"
  if ((${#MISSING_SUBVOLS[@]} > 0)); then
    warn "Cấu hình khai báo nhưng ổ chưa có: ${MISSING_SUBVOLS[*]} (sẽ được tạo mới, dữ liệu cũ không bị đụng)"
  fi
  ok "ổ khớp bố cục disko-btrfs, có thể giữ ESP/@home/@vms/@swap"
}

step_disk() {
  info "Bước 4/9: ổ đĩa đích"
  local cfg real=""
  cfg=$(neval config.disko.devices.disk.main.device --raw) \
    || die "Không đọc được disko.devices.disk.main.device."
  real=$(readlink -f "$cfg" 2>/dev/null || true)

  if [[ -b $real ]]; then
    printf 'Cấu hình khai báo ổ: %s\n' "$cfg"
    disk_info "$real"
    if ! confirm "Dùng ổ này?" y; then real=""; fi
  else
    warn "Ổ khai báo trong cấu hình ($cfg) không có trên máy này."
  fi

  DISK_ID=$cfg
  if [[ -z $real ]]; then
    pick_disk
    real=$DISK_REAL
    DISK_ID=$(stable_id_path "$real")
    if [[ $DISK_ID == "$real" ]]; then
      warn "Ổ không có đường dẫn /dev/disk/by-id, dùng tên $real (có thể đổi giữa các lần boot)."
    fi
    printf 'Ổ đã chọn:\n'
    disk_info "$real"
    set_disk_in_config "$DISK_ID"
  fi
  DISK_REAL=$real
  check_disk

  case $MODE in
    keep) keep_check ;;
    resume) check_resume ;;
    fresh) ;;
  esac
}

# ------------------------------------------------------------------ bước 5
step_hwconfig() {
  info "Bước 5/9: hardware-configuration.nix và kiểm tra cấu hình"
  local new="$WORK/hardware-configuration.nix" cur="hosts/$HOST/hardware-configuration.nix"

  nixos-generate-config --no-filesystems --show-hardware-config >"$new" \
    || die "nixos-generate-config thất bại."
  [[ -s $new ]] || die "hardware-configuration sinh ra bị rỗng."
  grep -q 'availableKernelModules' "$new" || die "hardware-configuration sinh ra trông không hợp lệ."
  if grep -Eq '^[[:space:]]*fileSystems' "$new"; then
    die "hardware-configuration chứa fileSystems, sẽ xung đột với disko."
  fi

  if [[ -f $cur ]]; then
    if cmp -s "$cur" "$new"; then
      ok "hardware-configuration.nix giống bản trong repo"
    else
      printf 'Khác biệt so với bản trong repo (- cũ, + mới sinh từ máy này):\n'
      diff -u "$cur" "$new" || true
      if confirm "Ghi đè $cur bằng bản mới?" y; then
        cp "$new" "$cur"
        gitc add -- "$cur"
        ok "đã cập nhật $cur"
      else
        warn "Giữ bản cũ. Nếu phần cứng khác thì hệ thống có thể không boot."
      fi
    fi
  else
    cp "$new" "$cur"
    gitc add -- "$cur"
    ok "đã tạo $cur"
  fi

  info "Đánh giá cấu hình '$HOST' (chưa động vào đĩa, có thể mất vài phút)"
  DRV=$(neval config.system.build.toplevel.drvPath --raw) \
    || die "Cấu hình không đánh giá được. Chưa có gì thay đổi trên đĩa."
  ok "cấu hình đánh giá thành công: $DRV"
}

# ------------------------------------------------------------------ bước 6
detect_username() {
  local guess=""
  if [[ -f modules/user.nix ]]; then
    guess=$(sed -n 's/^[[:space:]]*username[[:space:]]*=[[:space:]]*"\([^"]*\)";.*/\1/p' modules/user.nix | head -n1)
  fi
  ask USERNAME "Tên tài khoản người dùng" "${guess:-neo}"
}

step_summary() {
  info "Bước 6/9: xác nhận"
  detect_username

  local gib model mode_text
  gib=$(($(lsblk -bdno SIZE "$DISK_REAL") / 1024 / 1024 / 1024))
  model=$(lsblk -dno MODEL "$DISK_REAL" | sed 's/[[:space:]]*$//')
  case $MODE in
    fresh) mode_text="CÀI MỚI: xoá toàn bộ ổ" ;;
    keep) mode_text="CÀI LẠI: tạo lại @ và @nix, giữ phần còn lại" ;;
    resume) mode_text="TIẾP TỤC: bỏ qua bước phân vùng" ;;
  esac

  printf '\n'
  printf '  Repo        : %s (nhánh %s, commit %s)\n' "$REPO_DIR" "$(gitc rev-parse --abbrev-ref HEAD)" "$(gitc rev-parse --short HEAD)"
  printf '  Host        : %s\n' "$HOST"
  printf '  Chế độ      : %s\n' "$mode_text"
  printf '  Ổ đích      : %s (%s GiB, %s)\n' "$DISK_REAL" "$gib" "${model:-không rõ model}"
  printf '  Khai báo    : %s\n' "$DISK_ID"
  printf '  Tài khoản   : %s\n' "$USERNAME"
  if [[ $MODE == keep ]]; then
    printf '  Sẽ xoá      : subvolume @ và @nix (kể cả /etc, SSH host key, mật khẩu đã đặt)\n'
    printf '  Sẽ giữ      : ESP, @home, @vms, @swap\n'
  fi
  printf '\n'
  disk_info "$DISK_REAL"
  printf '\n'

  if ((DRY_RUN)); then
    ok "Dry-run: mọi kiểm tra đã qua. Chưa thay đổi gì trên đĩa."
    exit 0
  fi

  case $MODE in
    fresh)
      warn "Toàn bộ dữ liệu trên $DISK_REAL sẽ MẤT."
      confirm_typed "Gõ chính xác $DISK_REAL để xác nhận xoá:" "$DISK_REAL" || die "Không khớp, đã huỷ. Chưa có gì thay đổi."
      ;;
    keep)
      warn "Sẽ xoá và tạo lại @ và @nix trên $DISK_REAL."
      confirm_typed "Gõ XOA để xác nhận:" "XOA" || die "Không khớp, đã huỷ. Chưa có gì thay đổi."
      ;;
    resume)
      confirm "Build và cài vào $MNT?" y || die "Đã huỷ."
      ;;
  esac
}

# ------------------------------------------------------------------ bước 7
disko_ref() {
  local rev=""
  rev=$(nix eval --impure --raw --expr \
    'let l = builtins.fromJSON (builtins.readFile ./flake.lock); in l.nodes.disko.locked.rev' 2>/dev/null || true)
  if [[ $rev =~ ^[0-9a-f]{40}$ ]]; then
    printf 'github:nix-community/disko/%s' "$rev"
  else
    warn "Không đọc được phiên bản disko trong flake.lock, dùng bản mới nhất." >&2
    printf 'github:nix-community/disko'
  fi
}

check_mounts() {
  local m
  for m in "" /boot /home /nix; do
    mountpoint -q "$MNT$m" || die "$MNT$m chưa được mount sau bước disko. Dừng, không cài."
  done
  [[ $(findmnt -no FSTYPE "$MNT/boot") == vfat ]] || die "$MNT/boot không phải vfat (ESP)."
  [[ $(findmnt -no FSTYPE "$MNT") == btrfs ]] || die "$MNT không phải btrfs."
  findmnt -R "$MNT"
  ok "các điểm mount cần thiết đều có"
}

step_disk_apply() {
  if [[ $MODE == resume ]]; then
    info "Bước 7/9: bỏ qua phân vùng (chế độ tiếp tục)"
    check_mounts
    return 0
  fi

  info "Bước 7/9: phân vùng và mount"
  local ref
  ref=$(disko_ref)
  DISK_TOUCHED=1

  if [[ $MODE == fresh ]]; then
    nix run "$ref" -- --mode destroy,format,mount --flake ".#${HOST}"
  else
    mount -o subvolid=5 "$KEEP_ROOTDEV" "$TOPDIR"
    local s
    for s in @ @nix; do
      [[ -n $TOPDIR && $s == @* ]] || die "Tên subvolume không hợp lệ: '$s'."
      if [[ -d $TOPDIR/$s ]]; then
        btrfs subvolume delete --recursive "$TOPDIR/$s"
      fi
      btrfs subvolume create "$TOPDIR/$s"
    done
    for s in "${MISSING_SUBVOLS[@]}"; do
      [[ $s == @* ]] || die "Tên subvolume không hợp lệ: '$s'."
      btrfs subvolume create "$TOPDIR/$s"
    done
    btrfs subvolume list "$TOPDIR"
    umount "$TOPDIR"
    nix run "$ref" -- --mode mount --flake ".#${HOST}"
  fi
  check_mounts
}

# ------------------------------------------------------------------ bước 8
step_build_install() {
  info "Bước 8/9: build hệ thống vào đĩa đích rồi cài"

  local avail
  avail=$(df -BG --output=avail "$MNT/nix" | tail -n1 | tr -dc '0-9')
  ((avail >= MIN_FREE_GIB)) || die "Chỉ còn ${avail} GiB trống ở $MNT/nix, cần ít nhất ${MIN_FREE_GIB} GiB."
  ok "còn ${avail} GiB trống"

  mkdir -p "$MNT/install-tmp/cache"
  ONDISK_TMP=1
  export TMPDIR="$MNT/install-tmp"
  export XDG_CACHE_HOME="$MNT/install-tmp/cache"

  local mem_kb
  mem_kb=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
  if ((mem_kb <= 8 * 1024 * 1024)); then
    warn "RAM khoảng $((mem_kb / 1024 / 1024)) GiB. Evaluate/biên dịch vẫn dùng RAM, nên tạo swap tạm."
    if mountpoint -q "$MNT/swap"; then
      if confirm "Tạo swap tạm 8G ở $MNT/swap?" y; then
        rm -f "$MNT/swap/install-swap"
        if btrfs filesystem mkswapfile --size 8G "$MNT/swap/install-swap" && swapon "$MNT/swap/install-swap"; then
          SWAPFILE="$MNT/swap/install-swap"
          ok "đã bật swap tạm"
        else
          rm -f "$MNT/swap/install-swap"
          warn "Không tạo được swap tạm, tiếp tục không có."
        fi
      fi
    else
      warn "$MNT/swap chưa mount, bỏ qua swap tạm."
    fi
  fi

  info "Build (có thể rất lâu nếu cache không có sẵn)"
  SYSTEM=$(nix build \
    --store "$MNT" \
    --extra-substituters "$EXTRA_SUBSTITUTERS" \
    --extra-trusted-public-keys "$EXTRA_TRUSTED_KEYS" \
    --no-link --print-out-paths \
    ".#nixosConfigurations.${HOST}.config.system.build.toplevel") \
    || die "Build thất bại. Chạy lại script và chọn chế độ 3 để thử tiếp mà không phân vùng lại."
  [[ $SYSTEM =~ ^/nix/store/[a-z0-9]{32}-nixos-system-.+ ]] \
    || die "Kết quả build không giống một system NixOS: '$SYSTEM'."
  ok "đã build: $SYSTEM"

  nixos-install --root "$MNT" --system "$SYSTEM" --no-root-passwd \
    || die "nixos-install thất bại."
  ok "nixos-install xong"

  unset TMPDIR XDG_CACHE_HOME
  if [[ -n $SWAPFILE ]]; then
    swapoff "$SWAPFILE" && rm -f "$SWAPFILE"
    SWAPFILE=""
  fi
  rm -rf --one-file-system "$MNT/install-tmp"
  ONDISK_TMP=0
}

# ------------------------------------------------------------------ bước 9
check_key() { # $1 = private key. Chỉ cảnh báo, không dừng script.
  local key=$1 pub blob age
  if ! pub=$(ssh-keygen -y -P "" -f "$key" 2>/dev/null); then
    warn "Không đọc được key (có passphrase hoặc file hỏng). sops-nix cần key không đặt passphrase."
    return 1
  fi
  case $pub in
    ssh-ed25519\ *) ;;
    *) warn "Key không phải ed25519, sops-nix cấu hình dùng id_ed25519."; return 1 ;;
  esac
  blob=$(awk '{print $2}' <<<"$pub")
  if grep -qF "$blob" modules/admin.nix; then
    ok "key khớp authorizedKeys trong modules/admin.nix (SSH vào máy mới được)"
  else
    warn "Key không có trong modules/admin.nix: không SSH vào máy mới bằng key này được."
  fi
  if age=$(nix shell nixpkgs#ssh-to-age -c ssh-to-age <<<"$pub" 2>/dev/null) && [[ -n $age ]]; then
    if grep -qF "$age" secrets/.sops.yaml; then
      ok "key là recipient của secrets/.sops.yaml (giải mã được secrets)"
    else
      warn "age recipient $age chưa có trong secrets/.sops.yaml: sops sẽ không giải mã được secrets (vd winapps). Thêm vào .sops.yaml rồi chạy 'sops updatekeys'."
    fi
  else
    warn "Không kiểm tra được age recipient (ssh-to-age không chạy được)."
  fi
  return 0
}

step_user() {
  info "Bước 9/9: tài khoản, SSH key, bản repo"
  local home="$MNT/home/$USERNAME"

  nixos-enter --root "$MNT" -c "id -u $USERNAME" >/dev/null 2>&1 \
    || die "Tài khoản '$USERNAME' không tồn tại trong hệ thống vừa cài. Kiểm tra lại tên."

  # mật khẩu
  local tries=0 done_pw=0
  if confirm "Đặt mật khẩu cho $USERNAME ngay bây giờ?" y; then
    while ((tries < 3)); do
      if nixos-enter --root "$MNT" -c "passwd $USERNAME"; then done_pw=1; break; fi
      tries=$((tries + 1))
      warn "Đặt mật khẩu chưa thành công (lần $tries/3)."
    done
    if ((done_pw == 0)); then
      warn "Chưa đặt được mật khẩu. Sau khi boot, đăng nhập root bằng SSH key hoặc chroot lại để đặt."
    fi
  else
    warn "Bỏ qua. Không có mật khẩu thì không đăng nhập được vào máy."
  fi

  [[ -d $home ]] || install -d -m 755 "$home"

  # SSH key
  local keydst="$home/.ssh/id_ed25519" src
  if [[ -f $keydst ]]; then
    KEY_STATUS="đã có sẵn trong $home/.ssh (giữ nguyên)"
    ok "$KEY_STATUS"
    check_key "$keydst" || true
  else
    printf '\nsops-nix giải mã secrets bằng ~/.ssh/id_ed25519. Nếu key nằm trên USB khác,\n'
    printf 'mount nó (ví dụ: mount /dev/sdX1 /tmp/usb) ở một terminal khác trước khi nhập đường dẫn.\n'
    read -r -p "Đường dẫn tới id_ed25519 để chép vào máy mới (để trống = bỏ qua): " src </dev/tty \
      || die "Không đọc được từ terminal."
    src=${src/#\~/$HOME}
    if [[ -z $src ]]; then
      KEY_STATUS="CHƯA có: tự chép vào ~/.ssh/id_ed25519 (chmod 600) sau khi boot"
      warn "$KEY_STATUS"
    elif [[ ! -f $src ]]; then
      KEY_STATUS="CHƯA có: không thấy file '$src'"
      warn "$KEY_STATUS"
    else
      check_key "$src" || confirm "Key có vấn đề như trên. Vẫn chép?" n || src=""
      if [[ -n $src ]]; then
        install -d -m 700 "$home/.ssh"
        install -m 600 "$src" "$keydst"
        if [[ -f $src.pub ]]; then install -m 644 "$src.pub" "$keydst.pub"; fi
        nixos-enter --root "$MNT" -c "chown -R $USERNAME:users /home/$USERNAME/.ssh"
        KEY_STATUS="đã chép vào $home/.ssh/id_ed25519"
        ok "$KEY_STATUS"
      else
        KEY_STATUS="CHƯA có: bạn đã từ chối chép"
      fi
    fi
  fi

  # bản repo (module dotfiles cần ~/nixbox)
  local dest="$home/nixbox"
  if [[ -e $dest ]]; then
    local idx
    choose idx "$dest đã tồn tại (dữ liệu @home được giữ):" \
      "Giữ nguyên, cập nhật sau khi boot" \
      "Thay bằng bản vừa dùng để cài (bản cũ đổi tên thành nixbox.bak-<giờ>)"
    if [[ $idx == 1 ]]; then
      mv "$dest" "$dest.bak-$(date +%Y%m%d-%H%M%S)"
      cp -a "$REPO_DIR" "$dest"
    fi
  else
    cp -a "$REPO_DIR" "$dest"
  fi
  nixos-enter --root "$MNT" -c "chown -R $USERNAME:users /home/$USERNAME/nixbox"
  ok "bản repo ở ~/nixbox của $USERNAME"
}

step_finish() {
  printf '\n%sCài đặt xong.%s\n' "$C_GRN" "$C_OFF"
  printf '  SSH key  : %s\n' "$KEY_STATUS"
  printf '  Chưa commit/push gì cả. Thay đổi cục bộ trong ~/nixbox (xem bằng git status/git diff):\n'
  gitc -C "$REPO_DIR" status --short | sed 's/^/    /'
  printf '\nSau khi boot:\n'
  printf '  1. Đảm bảo ~/.ssh/id_ed25519 có mặt (chmod 600).\n'
  printf '  2. sudo nixos-rebuild switch --flake ~/nixbox#%s\n' "$HOST"
  printf '  3. Xem lại thay đổi cục bộ rồi tự commit/push khi muốn.\n\n'

  if confirm "Umount $MNT và khởi động lại ngay?" n; then
    cd /
    unmount_mnt
    reboot
  else
    printf 'Chưa khởi động lại. Khi sẵn sàng: umount -R %s && reboot\n' "$MNT"
  fi
}

# ------------------------------------------------------------------ chạy
main() {
  preflight
  step_repo
  step_host
  step_mode
  step_disk
  step_hwconfig
  step_summary
  step_disk_apply
  step_build_install
  step_user
  step_finish
}

main
