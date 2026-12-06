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
        inkscape
        gimp
        zathura
        imv
      ];
      programs = {
        helium.enable = true;
        zen-browser.enable = true;
        zalo.enable = true;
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
          "com.rtosta.zapzap"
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
          # Trình duyệt web
          "x-scheme-handler/http" = "zen-beta.desktop";
          "x-scheme-handler/https" = "zen-beta.desktop";
          "x-scheme-handler/chrome" = "zen-beta.desktop";
          "text/html" = "zen-beta.desktop";
          "application/x-extension-htm" = "zen-beta.desktop";
          "application/x-extension-html" = "zen-beta.desktop";
          "application/x-extension-shtml" = "zen-beta.desktop";
          "application/xhtml+xml" = "zen-beta.desktop";
          "application/x-extension-xhtml" = "zen-beta.desktop";
          "application/x-extension-xht" = "zen-beta.desktop";

          # Xem ảnh & PDF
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
