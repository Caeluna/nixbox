{ username, lib, ... }: {
  flake.modules.nixos.dotfiles = { ... }: {
    home-manager.users.${username} = { config, lib, ... }: {
      options.dotfiles.dir = lib.mkOption {
        type = lib.types.str;
        default = "${config.home.homeDirectory}/nixbox/config";
      };
      config.home.activation.dotfiles = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        src="${config.dotfiles.dir}"
        src="''${src%/}"
        dst="${config.xdg.configHome}"
        echo "dotfiles: bắt đầu (nguồn=$src, đích=$dst)"
        if [ ! -d "$src" ]; then
          echo "dotfiles: không thấy thư mục nguồn $src, bỏ qua"
        elif [ -z "$dst" ]; then
          echo "dotfiles: đích rỗng, bỏ qua"
        else
          # Bước 1: gỡ symlink hỏng đang trỏ vào repo
          echo "dotfiles: [1/2] quét symlink hỏng trong $dst"
          broken_n=0
          while IFS= read -r -d "" broken; do
            case "$(readlink "$broken")" in
              "$src"/*)
                echo "dotfiles:   gỡ symlink hỏng $broken"
                $DRY_RUN_CMD rm -f "$broken"
                broken_n=$((broken_n + 1))
                ;;
            esac
          done < <(find "$dst" -xtype l -print0 2>/dev/null)
          echo "dotfiles:   đã gỡ $broken_n symlink hỏng"

          # Bước 2: link từng file trong repo
          total="$(find "$src" -type f -not -path '*/.git/*' | wc -l)"
          echo "dotfiles: [2/2] thấy $total file trong repo"
          linked=0; same=0; replaced=0; skipped=0

          while IFS= read -r -d "" f; do
            rel="''${f#"$src"/}"
            target="$dst/$rel"

            if [ -L "$target" ] && [ "$(readlink "$target")" = "$f" ]; then
              same=$((same + 1))
              continue
            fi

            # target và f là cùng một file nhưng target không phải symlink đúng:
            # thường do thư mục cha là symlink vào repo, xóa sẽ mất file thật
            if [ "$target" -ef "$f" ]; then
              echo "dotfiles:   BỎ QUA $rel (thư mục cha đang là symlink vào repo)"
              skipped=$((skipped + 1))
              continue
            fi

            if [ -e "$target" ] || [ -L "$target" ]; then
              echo "dotfiles:   xóa file cũ $target"
              $DRY_RUN_CMD rm -f "$target"
              replaced=$((replaced + 1))
            fi

            $DRY_RUN_CMD mkdir -p "$(dirname "$target")"
            $DRY_RUN_CMD ln -s "$f" "$target"
            echo "dotfiles:   đã link $rel"
            linked=$((linked + 1))
          done < <(find "$src" -type f -not -path '*/.git/*' -print0)

          echo "dotfiles: xong: link mới $linked, giữ nguyên $same, ghi đè $replaced, bỏ qua $skipped"
        fi
      '';
    };
  };
  flake.modules.nixos.link-config = { ... }: {
    home-manager.users.${username} =
      { config, ... }:
      let
        root = ../../config; # chỉnh theo vị trí thật trong repo
        dir = "${config.home.homeDirectory}/nixbox/config";
        files = lib.filesystem.listFilesRecursive root;
        relOf = f: lib.removePrefix "./" (lib.path.removePrefix root f);
      in
      {
        xdg.configFile = lib.listToAttrs (
          map (
            f:
            let
              rel = relOf f;
            in
            lib.nameValuePair rel {
              source = config.lib.file.mkOutOfStoreSymlink "${dir}/${rel}";
              force = true;
            }
          ) files
        );
      };
  };
}
