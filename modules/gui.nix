{ inputs, username, ... }:
{
  flake.modules.nixos.umbrielnoctalia = { pkgs, ... }: {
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
    home-manager.users.${username} = {
      imports = [
        inputs.noctalia.homeModules.default
        inputs.umbriel.homeModules.default
        inputs.luciole.homeModules.default
      ];
      programs.umbriel.enable = true;
      programs.noctalia.enable = true;
      programs.luciole.enable = true;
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

  flake.modules.nixos.fonts = { pkgs, ... }: {
    fonts = {
      enableDefaultPackages = true;
      fontDir.enable = true;
      fontconfig = {
        enable = true;
      };
      packages = with pkgs; [
        corefonts
        vista-fonts
        liberation_ttf
        carlito
        caladea
        cascadia-code
        jetbrains-mono
        fira-code
        hack-font
        nerd-fonts.jetbrains-mono
        inter
        roboto
        noto-fonts
        noto-fonts-cjk-sans
        noto-fonts-color-emoji
        font-awesome
      ];
    };
  };

  flake.modules.nixos.winapps = { pkgs, ... }: {
    home-manager.users.${username} = { config, ... }: {
      imports = [ inputs.sops-nix.homeManagerModules.sops ];

      home.packages = with inputs.winapps.packages.${pkgs.stdenv.hostPlatform.system}; [
        winapps
        winapps-launcher
      ];

      sops = {
        age.keyFile = "${config.xdg.configHome}/sops/age/keys.txt";
        defaultSopsFile = inputs.self + "/secrets/winapps.yaml";

        secrets."winapps/user" = { };
        secrets."winapps/password" = { };

        templates."winapps.conf" = {
          path = "${config.xdg.configHome}/winapps/winapps.conf";
          content = ''
            RDP_USER="${config.sops.placeholder."winapps/user"}"
            RDP_PASS="${config.sops.placeholder."winapps/password"}"
            RDP_DOMAIN=""
            RDP_IP=""
            WAFLAVOR="libvirt"
            VM_NAME="10"
            AUTOPAUSE="on"
            AUTOPAUSE_TIME="300"
          '';
        };
      };
    };
  };
}
