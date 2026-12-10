{ username, inputs, ... }:
{
  flake.modules.nixos.office = { pkgs, ... }: {
    home-manager.users.${username} = {
      imports = [
        inputs.zen-browser.homeModules.default
        inputs.helium-browser.homeModules.default
        inputs.zalo-for-linux.homeModules.default
      ];
      home.packages = with pkgs; [
        (onlyoffice-desktopeditors.overrideAttrs (oldAttrs: {
          postInstall = (oldAttrs.postInstall or "") + ''
            wrapProgram $out/bin/onlyoffice-desktopeditors \
              --add-flags "--system-title-bar"
          '';
        }))
        wpsoffice
        zapfast
        inkscape
        gimp
        zathura
        imv
      ];
      programs = {
        helium.enable = true;
        zen-browser = {
          enable = true;
          setAsDefaultBrowser = true;
        };
        zalo.enable = true;
        mpv = {
          enable = true;
          config = {
            # Chất lượng hình
            profile = "high-quality";
            vo = "gpu-next";
            gpu-api = "vulkan";
            hwdec = "auto-safe";

            # Chuyển động mượt, hết giật hình ở phim 24fps trên màn 60Hz
            video-sync = "display-resample";
            interpolation = true;
            tscale = "oversample";

            # Hành vi
            save-position-on-quit = true;
            keep-open = true;

            # Phụ đề / âm thanh
            sub-auto = "fuzzy";
            slang = "vi,vie,en,eng";
            alang = "vi,vie,en,eng";
            sub-font-size = 42;
            sub-border-size = 2.5;

            # Giao diện: tắt OSC gốc để uosc thay thế
            osc = false;
            osd-bar = false;
            border = false;

            # Chụp màn hình
            screenshot-format = "png";
            screenshot-directory = "~/Pictures/mpv";
          };

          scripts = with pkgs.mpvScripts; [
            uosc # thanh điều khiển hiện đại, chọn phụ đề/audio bằng chuột
            thumbfast # ảnh thu nhỏ khi rê chuột trên thanh tua
          ];
        };
      };
    };
  };
  flake.modules.nixos.printing = { ... }: {
    services.printing.enable = true;
  };
  flake.modules.nixos.appimage = { ... }: {
    programs.appimage = {
      enable = true;
      binfmt = true;
    };
  };
  flake.modules.nixos.flatpak = { ... }: {
    services.flatpak.enable = true;
    home-manager.users.${username} = {
      imports = [ inputs.nix-flatpak.homeManagerModules.nix-flatpak ];
      services.flatpak = {
        enable = true;
        packages = [
          "com.tencent.WeChat"
        ];
        update.auto = {
          enable = true;
          onCalendar = "weekly";
        };
      };
    };
  };
  flake.modules.nixos.defaultapps = { ... }: {
    home-manager.users.${username} = {
      xdg.mimeApps = {
        enable = true;
        defaultApplications = {
          "image/png" = "imv.desktop";
          "image/jpeg" = "imv.desktop";
          "image/webp" = "imv.desktop";
          "image/gif" = "imv.desktop";
          "application/pdf" = "org.pwmt.zathura.desktop";
        };
      };
    };
  };

}
