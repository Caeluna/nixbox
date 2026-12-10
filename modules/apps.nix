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
      };
    };
  };
  flake.modules.nixos.multimedia = _: {
    home-manager.users.${username} = { pkgs, ... }: {
      home.packages = with pkgs; [
        ffmpeg
        yt-dlp
        termusic
        youtube-tui
        spotatui
      ];
      programs.mpv = {
        enable = true;
        config = {
          # Video quality & rendering
          profile = "high-quality";
          vo = "gpu-next";
          gpu-api = "vulkan";
          hwdec = "auto-safe";

          # Smooth motion / frame interpolation
          video-sync = "display-resample";
          interpolation = true;
          tscale = "oversample";

          # Playback behavior
          save-position-on-quit = true;
          keep-open = true;

          # Subtitles & audio tracks
          sub-auto = "fuzzy";
          slang = "vi,vie,en,eng";
          alang = "vi,vie,en,eng";
          sub-font-size = 42;
          sub-border-size = 2.5;

          # UI (disable built-in OSC/bar for uosc)
          osc = false;
          osd-bar = false;
          border = false;

          # Screenshots
          screenshot-format = "png";
          screenshot-directory = "~/Pictures/mpv";
        };

        scripts = with pkgs.mpvScripts; [
          uosc # modern UI & track switcher
          thumbfast # seekbar thumbnail previews
        ];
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
