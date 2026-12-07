# 📦 Installation Guide

[← Back to README](../README.md)

## Contents

- [Choose a procedure](#choose-a-procedure)
- [Before you begin](#before-you-begin)
- [A. Remote install (trudy)](#a-remote-install-trudy)
- [B. USB install (ws, ms)](#b-usb-install-ws-ms)
- [C. Reinstall and keep data](#c-reinstall-and-keep-data)
- [D. Raspberry Pi 4 (pi)](#d-raspberry-pi-4-pi)
- [Reference: disk layout](#reference-disk-layout)
- [Reference: build and install from a live system](#reference-build-and-install-from-a-live-system)
- [Troubleshooting](#troubleshooting)

## Choose a procedure

| I want to | Hosts | Procedure | Target disk |
|---|---|---|---|
| Install a cloud VM over SSH | `trudy` | [A](#a-remote-install-trudy) | **Erased** |
| Install a PC from a USB stick | `ws`, `ms` | [B](#b-usb-install-ws-ms) | **Erased** |
| Reinstall a disko-installed host | `trudy`, `ws`, `ms` | [C](#c-reinstall-and-keep-data) | Partly kept |
| Set up or update a Raspberry Pi 4 | `pi` | [D](#d-raspberry-pi-4-pi) | **Erased** when flashing |

> [!WARNING]
> Procedures A, B and C have not yet been tested with this repository. Try them on a disposable VM first and keep backups.

## Before you begin

For any procedure that erases a disk, or reinstalls a system:

- [ ] Back up your data to another disk or machine.
- [ ] Back up `~/.ssh/id_ed25519` if the host decrypts secrets with it.
- [ ] Shut down VMs, then back up their images and definitions (`virsh dumpxml`).
- [ ] Commit and push local changes.
- [ ] Evaluate the target host without errors (see [Usage](../README.md#-usage)). For B, evaluate after step 4.

> [!NOTE]
> Flakes in a Git repository ignore untracked files. Run `git add` on every new file before evaluating or building.

---

## A. Remote install (trudy)

Installs `trudy` with [nixos-anywhere](https://github.com/nix-community/nixos-anywhere).

**Requirements**

- An Ampere A1 (aarch64) VM with UEFI boot and at least 1.5 GB of RAM
- SSH key access as `ubuntu`, with passwordless sudo
- Access to the OCI serial console for recovery

### 1. Check the VM

On the VM, check that the target disk matches `disko.devices.disk.main.device`, and that it boots with UEFI:

```bash
lsblk
[ -d /sys/firmware/efi ] && echo UEFI
```

### 2. Install

> [!CAUTION]
> This erases the entire target disk.

From the repository directory on your own machine:

```bash
nix run github:nix-community/nixos-anywhere -- \
  --flake .#trudy \
  --target-host ubuntu@<ip> \
  -i ~/.ssh/id_ed25519 \
  --build-on remote \
  --generate-hardware-config nixos-generate-config ./hosts/trudy/hardware-configuration.nix
```

If kexec fails because of the architecture, pass an aarch64 image with `--kexec`.

### 3. Finish

```bash
ssh-keygen -R <ip>
ssh -t root@<ip> passwd neo
git add hosts/trudy/hardware-configuration.nix
git commit -m "trudy: add hardware configuration"
```

---

## B. USB install (ws, ms)

> [!CAUTION]
> This erases the entire target disk, including any other operating system on it.

> [!TIP]
> [`scripts/install.sh`](../scripts/install.sh) automates this procedure and the reinstall in [C](#c-reinstall-and-keep-data) for `ws`, `ms` and other disko hosts. Run it as root from the NixOS installer: it asks for the host, disk, mode, user and SSH key, and checks each step before the disk is touched. `--dry-run` runs the checks and stops before any change. It never commits or pushes. The manual steps below remain the reference.

### 1. Boot and clone

Boot the NixOS installer in UEFI mode, connect to the network and open a root shell (`sudo -i`). Then clone the repository, switching branches if needed:

```bash
nix-shell -p git
git clone https://github.com/Caeluna/nixbox.git
cd nixbox
```

### 2. Identify the target disk

```bash
lsblk -o NAME,SIZE,MODEL,SERIAL,FSTYPE,MOUNTPOINTS
ls -l /dev/disk/by-id/
```

### 3. Configure disko

In `hosts/<host>/configuration.nix`, add `modules.nixos.disko-btrfs` to `imports`, then add:

```nix
disko.devices.disk.main.device = "/dev/disk/by-id/<disk>";
```

### 4. Generate the hardware configuration

Leave out filesystems, so it does not conflict with disko:

```bash
nixos-generate-config --no-filesystems --show-hardware-config \
  > hosts/<host>/hardware-configuration.nix
```

### 5. Partition, format and mount

```bash
nix --extra-experimental-features 'nix-command flakes' \
  run github:nix-community/disko -- --mode destroy,format,mount --flake .#<host>
findmnt -R /mnt
```

### 6. Build and install

Follow [build and install from a live system](#reference-build-and-install-from-a-live-system). Then set the user password:

```bash
nixos-enter --root /mnt -c 'passwd neo'
```

### 7. Keep the repository

Copy the modified repository to the new system **before rebooting**:

```bash
cp -a . /mnt/home/neo/nixbox
nixos-enter --root /mnt -c 'chown -R neo:users /home/neo/nixbox'
reboot
```

### 8. After the first boot

1. Restore `~/.ssh/id_ed25519` (mode `600`) and your data.
2. Run `sudo nixos-rebuild switch --flake ~/nixbox#<host>`.
3. Commit and push.

---

## C. Reinstall and keep data

Only for hosts **already installed with `disko-btrfs` and all the [subvolumes](#reference-disk-layout)**.

> [!CAUTION]
> You must use disko's `mount` mode. The nixos-anywhere default erases the whole disk.

Data in `@` and `@nix` is lost, including `/etc`, most of `/var`, SSH host keys and passwords set with `passwd`.

### 1. Boot into the installer

- **`ws`, `ms`:** boot the NixOS USB installer and open a root shell.
- **`trudy`:** run this from your own machine, then `ssh root@<ip>`:

```bash
nix run github:nix-community/nixos-anywhere -- \
  --flake .#trudy --target-host root@<ip> --phases kexec
```

### 2. Recreate `@` and `@nix`

In the installer, find and mount the top-level subvolume:

```bash
lsblk -o NAME,SIZE,FSTYPE,PARTLABEL,MOUNTPOINTS
mkdir -p /tmp/top
mount -o subvolid=5 /dev/disk/by-partlabel/disk-main-root /tmp/top
btrfs subvolume list /tmp/top
```

Confirm that this is the right disk. The next command also deletes any subvolume nested inside `@` or `@nix`.

```bash
for s in @ @nix; do
  btrfs subvolume delete --recursive "/tmp/top/$s" &&
  btrfs subvolume create "/tmp/top/$s" || break
done

btrfs subvolume list /tmp/top
umount /tmp/top
```

Stop if any command fails.

### 3a. Reinstall `trudy`

From your own machine:

```bash
nix run github:nix-community/nixos-anywhere -- \
  --flake .#trudy --target-host root@<ip> \
  --phases disko,install,reboot \
  --disko-mode mount \
  --build-on remote \
  --generate-hardware-config nixos-generate-config ./hosts/trudy/hardware-configuration.nix
```

Then run `ssh-keygen -R <ip>` and set the password with `ssh -t root@<ip> passwd neo`. Commit the hardware configuration if it changed.

### 3b. Reinstall `ws` or `ms`

In the USB installer, using a branch that contains the host's disko configuration:

```bash
nix-shell -p git
git clone https://github.com/Caeluna/nixbox.git && cd nixbox

nix --extra-experimental-features 'nix-command flakes' \
  run github:nix-community/disko -- --mode mount --flake .#<host>
findmnt -R /mnt   # check /, /boot, /home, /nix, /swap and VM images

nixos-generate-config --no-filesystems --root /mnt \
  --show-hardware-config > hosts/<host>/hardware-configuration.nix
```

Next, follow [build and install from a live system](#reference-build-and-install-from-a-live-system). Then:

```bash
nixos-enter --root /mnt -c 'passwd neo'
reboot
```

The existing `~/nixbox` is kept. Update it after booting, and commit the new hardware configuration if it differs.

---

## D. Raspberry Pi 4 (pi)

`pi` is built as an SD card image on `ws`. After the first boot, update it over SSH without flashing again.

| | `pi` |
|---|---|
| Boot | Pi firmware → U-Boot → extlinux |
| Partitions | `FIRMWARE` (FAT32) and `NIXOS_SD` (ext4) |
| `hardware-configuration.nix` | Not needed: the SD image module defines the filesystems |
| Modules | `common` (no `boot`, `btrfs` or disko) |

Keep the `sd-image-aarch64.nix` import in `hosts/pi/configuration.nix`. The running system needs it too.

**Requirements**

- `ws` with `boot.binfmt.emulatedSystems = [ "aarch64-linux" ];` already applied
- An SD card of at least 8 GB (a USB SSD also works if the Pi's EEPROM allows USB boot)
- A wired network connection: the image contains no Wi-Fi credentials
- The private key matching one of the keys in [`modules/admin.nix`](../modules/admin.nix)

### 1. Build the image

On `ws`, in the repository directory:

```bash
sudo nixos-rebuild switch --flake .#ws   # only needed to enable binfmt
nix build .#nixosConfigurations.pi.config.system.build.sdImage
ls -lh result/sd-image/
```

### 2. Flash the card

Find the card. Compare the output before and after inserting it:

```bash
lsblk -o NAME,SIZE,MODEL,TRAN,RM,MOUNTPOINTS
```

Unmount any mounted partition with `udisksctl unmount -b /dev/<partition>`.

> [!CAUTION]
> This erases the target. Write to the whole disk (`/dev/sdX` or `/dev/mmcblkN`), not to a partition. Check the name twice.

```bash
zstdcat result/sd-image/*.img.zst |
  sudo dd of=/dev/sdX bs=4M iflag=fullblock oflag=direct status=progress conv=fsync
```

### 3. First boot

Insert the card, connect the network cable, then power on. Find the IP address in the router's DHCP list. A DHCP reservation keeps it stable.

```bash
ssh root@<ip>
passwd neo
lsblk
df -h /
systemctl --failed
```

The root partition and filesystem should fill the card.

### 4. If the root partition did not grow

This has happened on this host, and the cause is not yet known. Failed services can follow if `/` is full.

First, **before rebooting**, save the log:

```bash
journalctl --no-pager -b -u expand-root-partition -u register-nix-paths
```

Then check the device names with `lsblk`. The commands below are for an SD card with root on `/dev/mmcblk0p2`; a USB SSD uses other names.

> [!CAUTION]
> This changes the partition table. Save the output of the first command on another machine.

Run as root, one command at a time. Stop if one fails.

```bash
sfdisk -d /dev/mmcblk0                          # current table: save it
echo ",+," | sfdisk -N2 --no-reread /dev/mmcblk0
partprobe /dev/mmcblk0
lsblk /dev/mmcblk0                              # p2 should now fill the card
resize2fs /dev/mmcblk0p2
df -h /
```

If `lsblk` still shows the old size, reboot, then run `resize2fs`.

Finally, restart the failed services:

```bash
nix-store -q --hash /run/current-system   # must print a hash; otherwise stop
systemctl reset-failed
systemctl restart home-manager-neo mandb  # adjust to what failed
systemctl --failed
```

Do not create `/nix-path-registration` by hand.

### 5. Copy the dotfiles

The `dotfiles` module links files from `/home/neo/nixbox/config` into `~/.config`. `nixos-rebuild --target-host` does not copy that directory. From `ws`, as `neo`, use **one** of these:

**rsync** (includes uncommitted changes). Preview with `-n`, then remove it:

```bash
rsync -avn --exclude=/.git --exclude=/result --filter=':- .gitignore' \
  ~/nixbox/ neo@<ip>:nixbox/
```

This overwrites different files and does not delete extra ones. Edit on `ws`, not on the Pi.

**Git** (committed and pushed changes). Run on the Pi as `neo`. If `git` is missing, prefix the clone with `nix shell nixpkgs#git -c`.

```bash
git clone -b neo https://github.com/Caeluna/nixbox.git ~/nixbox   # first time
git -C ~/nixbox pull --ff-only                                    # later
```

After the first copy, and whenever files in `config/` are added, removed or renamed, recreate the links:

```bash
ssh root@<ip> systemctl restart home-manager-neo
```

> [!WARNING]
> Existing files at the link destinations in `~/.config` are deleted without a backup.

### 6. Update the system

Run on `ws` as `neo`, **without `sudo`**, so that SSH uses your key. First, `git add` any new files and check that the configuration builds:

```bash
nixos-rebuild build --flake .#pi
```

Then choose:

| The change affects | Do this |
|---|---|
| Networking: interfaces, NetworkManager, firewall, SSH, VPN, `root` keys | [Test first](#test-network-changes-first), then switch |
| Kernel, initrd or boot parameters | [Switch and reboot](#kernel-and-boot-changes) |
| Anything else | Switch |

```bash
nixos-rebuild switch --flake .#pi --target-host root@<ip>
```

If you are not sure whether a change affects the connection, test it first.

#### Test network changes first

`test` activates the configuration now, but does **not** make it the boot default. A reboot returns to the previous boot default.

It does **not** roll back by itself. If you lose the connection, power-cycle the Pi, or use the safety timer.

1. Optional safety timer: reboot the Pi in 5 minutes unless cancelled. Recommended if you cannot easily reach it.

   ```bash
   ssh root@<ip> systemd-run --unit=net-guard --on-active=5min systemctl reboot
   ```

2. Activate:

   ```bash
   nixos-rebuild test --flake .#pi --target-host root@<ip>
   ```

3. Check that a **new** SSH connection works. Use the new address if it changed.

   ```bash
   ssh -o ControlMaster=no -o ControlPath=none root@<ip> systemctl --failed
   ```

   Also check whatever you changed, such as the firewall or VPN.

4. If everything works, cancel the timer (if you set it), then make the change permanent:

   ```bash
   ssh root@<ip> systemctl stop net-guard.timer
   nixos-rebuild switch --flake .#pi --target-host root@<ip>
   ```

   If it does not work, do nothing and let the timer reboot the Pi, or power-cycle it.

> [!NOTE]
> A reboot does not undo changes to stored data, including network settings saved outside the Nix configuration.

#### Kernel and boot changes

`test` does not load a new kernel or apply new boot parameters, so it cannot verify them. Have physical access to the Pi, with a screen and keyboard or a serial console, to pick an older generation if it fails to boot.

```bash
nixos-rebuild switch --flake .#pi --target-host root@<ip>
ssh root@<ip> reboot
```

`nixos-rebuild` does not update the `FIRMWARE` partition or the Pi's EEPROM.

### 7. Roll back

If SSH still works:

```bash
ssh root@<ip> nixos-rebuild switch --rollback
```

This restores the previous system generation, not your data or the dotfiles copied in step 5.

---

## Reference: disk layout

Used by A, B and C. The [`disko-btrfs`](../modules/disko.nix) module creates a GPT disk with a 1 GiB ESP at `/boot`. The remaining space is Btrfs:

| Subvolume | Mount point | On reinstall (C) |
|---|---|---|
| `@` | `/` | Recreated |
| `@nix` | `/nix` | Recreated |
| `@home` | `/home` | Kept |
| `@vms` | `/var/lib/libvirt/images` | Kept |
| `@swap` | `/swap` | Kept |

The ESP is also kept on reinstall.

- Keep `disko-btrfs` imported after installation: it generates `fileSystems`.
- `nixos-rebuild` does not repartition. Changing the layout in Nix does not change the disk.
- Procedure C requires unchanged disk and partition names, which determine the partition labels.

## Reference: build and install from a live system

Used by B and C (`ws`, `ms`).

The live USB keeps new store paths in RAM (`/nix/.rw-store`). A large system can fill it, and raising a fixed size limit only delays the problem as the configuration grows. Instead, **build directly into the store on the target disk**, so the available space follows the disk, not the RAM.

Run as root, from the repository directory, after the target disk is **mounted at `/mnt`**.

**1. Keep caches and temporary files on the disk**

```bash
mkdir -p /mnt/install-tmp/cache
export TMPDIR=/mnt/install-tmp
export XDG_CACHE_HOME=/mnt/install-tmp/cache
```

**2. Optional: add swap on low-memory machines**

Evaluating and compiling still use RAM, even though the store is on disk. On a machine with 8 GB of RAM or less:

```bash
rm -f /mnt/swap/install-swap
btrfs filesystem mkswapfile --size 8G /mnt/swap/install-swap
swapon /mnt/swap/install-swap
```

**3. Build into the target store**

```bash
system=$(nix --extra-experimental-features 'nix-command flakes' build \
  --store /mnt \
  --extra-substituters "auto?trusted=1 https://noctalia.cachix.org https://umbriel.cachix.org" \
  --extra-trusted-public-keys "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4= umbriel.cachix.org-1:JfNq/2yg2S6D6z4Z2dVSZrZlDPQTKtexB6GAVLD98nw=" \
  --no-link --print-out-paths \
  .#nixosConfigurations.<host>.config.system.build.toplevel)

echo "$system"
```

- `--store /mnt` places flake inputs, derivations and build outputs on the target disk.
- `auto?trusted=1` reuses paths already present on the live system.
- The Cachix entries avoid compiling Umbriel and Noctalia when cached builds are available.

Continue only if the command succeeds and prints a `/nix/store/...-nixos-system-...` path.

**4. Install the system you just built**

```bash
nixos-install --root /mnt --system "$system" --no-root-passwd
```

**5. Clean up**

```bash
unset TMPDIR XDG_CACHE_HOME
rm -rf /mnt/install-tmp
```

If you created temporary swap:

```bash
swapoff /mnt/swap/install-swap && rm /mnt/swap/install-swap
```

---

## Troubleshooting

| Symptom | Hosts | What to check |
|---|---|---|
| `No space left on device` during installation | `ws`, `ms` | See [build and install from a live system](#reference-build-and-install-from-a-live-system); use `df -h` to find the full filesystem |
| Conflicting `fileSystems` definitions | disko hosts | `hardware-configuration.nix` must not declare filesystems |
| `disk-main-*` not found | disko hosts | The disk was not created with this layout. Stop; do not try `format` mode |
| No SSH after reboot | `trudy` | OCI serial console, IP address and security list |
| No SSH after boot | `pi` | Network cable, DHCP list, HDMI output, SSH key |
| Boot drops to emergency mode | disko hosts | All declared subvolumes exist |
| Secrets fail to decrypt | `ws`, `ms` | `~/.ssh/id_ed25519` was restored correctly |
| `/` is small, or services fail after the first boot | `pi` | See [If the root partition did not grow](#4-if-the-root-partition-did-not-grow) |
| `Exec format error` while building | `pi` | binfmt is enabled on the build machine |
