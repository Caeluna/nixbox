{ inputs, username, ... }:
{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      imports = [
        inputs.umbriel.nixosModules.default
        inputs.noctalia.nixosModules.default
      ];

      programs.umbriel.enable = true;

      nix.settings = {
        extra-substituters = [
          "https://noctalia.cachix.org"
          "https://umbriel.cachix.org"
        ];
        extra-trusted-public-keys = [
          "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
          "umbriel.cachix.org-1:JfNq/2yg2S6D6z4Z2dVSZrZlDPQTKtexB6GAVLD98nw="
        ];
      };

      environment.systemPackages = with pkgs; [
        wayland
        qt6.qtwayland
        glib
      ];

      services.displayManager.noctalia-greeter = {
        enable = true;
        passwordlessSyncUsers = [ username ];
        # settings.session.default = "umbriel";
      };

      security.polkit.enable = true;

      # Secret Service for credential storage and automatic unlock via PAM
      services.oo7.enable = true;
      security.pam.services.greetd.oo7.enable = true;

      # recommended services for noctalia
      services.upower.enable = true;
      services.power-profiles-daemon.enable = true;

      # Font
      fonts = {
        enableDefaultPackages = true;
        fontDir.enable = true;

        fontconfig = {
          enable = true;
          defaultFonts = {
            sansSerif = [
              "Inter"
              "Roboto"
              "DejaVu Sans"
            ];
            serif = [
              "Liberation Serif"
              "DejaVu Serif"
            ];
            monospace = [
              "JetBrains Mono"
              "Fira Code"
            ];
            emoji = [ "Noto Color Emoji" ];
          };
        };

        packages = with pkgs; [
          # Windows compatibility (MS fonts cổ điển & Vista)
          corefonts
          vista-fonts
          liberation_ttf
          carlito # Thay thế tương thích metric cho Calibri
          caladea # Thay thế tương thích metric cho Cambria

          # Programming
          cascadia-code
          jetbrains-mono
          fira-code
          hack-font
          nerd-fonts.jetbrains-mono

          # UI fonts
          inter
          roboto

          # Unicode and multilingual
          noto-fonts
          noto-fonts-cjk-sans
          noto-fonts-color-emoji

          # Symbols
          font-awesome
        ];
      };

    };

  flake.modules.homeManager.desktop = {
    imports = [
      inputs.noctalia.homeModules.default
      inputs.umbriel.homeModules.default
      inputs.luciole.homeModules.default
    ];
    programs.umbriel.enable = true;
    programs.noctalia.enable = true;

    programs.luciole.enable = true;

    # Default applications (see office.nix for the apps themselves)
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
  flake.modules.homeManager.winapps =
    { pkgs, ... }:
    let
      system = pkgs.stdenv.hostPlatform.system;
    in
    {
      home.packages = [
        inputs.winapps.packages.${system}.winapps
        inputs.winapps.packages.${system}.winapps-launcher
      ];
    };
}
