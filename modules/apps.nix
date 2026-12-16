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
        onlyoffice-desktopeditors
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

  flake.modules.nixos.ws-printing = { pkgs, ... }: {
    services.printing = {
      enable = true;
      browsing = true;
      drivers = with pkgs; [ samsung-unified-linux-driver ];
    };
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };
    hardware.sane.enable = true;
  };

  flake.modules.nixos.ms-printing = { pkgs, ... }: {
    # PRINTING - CUPS
    services.printing = {
      enable = true;
      browsing = true;

      drivers = with pkgs; [
        # -- GENERIC PRINTER DRIVERS
        # gutenprint
        # foomatic-db
        # foomatic-db-ppds
        # foomatic-db-nonfree

        # -- HP
        # hplip
        hplipWithPlugin

        # -- BROTHER
        brlaser
        # brgenml1lpr
        # brgenml1cupswrapper

        # -- SAMSUNG / HP 135w
        # splix
        samsung-unified-linux-driver

        # -- EPSON / CANON
        # epson-escpr
        epson-escpr2
        # cnijfilter2
      ];
    };

    # USB PRINTING
    services.ipp-usb.enable = true;

    # NETWORK PRINTER DISCOVERY
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };

    # OPTIONAL GUI
    # programs.system-config-printer.enable = true;

    # SCANNING
    hardware.sane.enable = true;

    # OPTIONAL: Remote scanning over network
    # services.saned.enable = true;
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
