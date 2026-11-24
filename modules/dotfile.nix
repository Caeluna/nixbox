{ username, ... }: {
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

        case "$dst" in /?*) ;; *) echo "dotfiles: dst không hợp lệ"; exit 1;; esac

        if [ -d "$src" ]; then
          # 1. Gỡ symlink hỏng trỏ vào repo (chỉ quét các thư mục app có trong repo)
          for top in "$src"/*/; do
            [ -d "$top" ] || continue
            name="$(basename "$top")"
            [ -d "$dst/$name" ] || continue
            find "$dst/$name" -xtype l 2>/dev/null | while IFS= read -r broken; do
              case "$(readlink "$broken" || true)" in
                "$src"/*)
                  echo "dotfiles: gỡ symlink hỏng $broken"
                  $DRY_RUN_CMD rm -f "$broken"
                  ;;
              esac
            done
          done

          # 2. Đồng bộ từng file
          find "$src" -type f -not -path '*/.git/*' | while IFS= read -r f; do
            rel="''${f#"$src"/}"
            target="$dst/$rel"

            # Gỡ symlink thư mục cha cũ (kiểu module cũ)
            d="$dst"
            parent_rel="$(dirname "$rel")"
            if [ "$parent_rel" != "." ]; then
              while IFS= read -r part; do
                [ -z "$part" ] && continue
                d="$d/$part"
                if [ -L "$d" ]; then
                  echo "dotfiles: gỡ symlink thư mục cũ $d"
                  $DRY_RUN_CMD rm -f "$d"
                fi
              done < <(printf '%s\n' "$parent_rel" | tr '/' '\n')
            fi

            # Đã trỏ đúng đích thì bỏ qua
            if [ -L "$target" ] && [ "$(readlink "$target")" = "$f" ]; then
              continue
            fi

            # Có file hoặc symlink khác thì xóa (không backup)
            if [ -e "$target" ] || [ -L "$target" ]; then
              echo "dotfiles: xóa $target"
              $DRY_RUN_CMD rm -f "$target"
            fi

            $DRY_RUN_CMD mkdir -p "$(dirname "$target")"
            $DRY_RUN_CMD ln -s "$f" "$target"
            echo "dotfiles: đã link $rel"
          done
        else
          echo "dotfiles: không thấy thư mục $src, bỏ qua"
        fi
      '';
    };
  };
}
