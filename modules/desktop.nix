{ inputs, username, ... }:
{
  flake.modules.nixos.desktop-un = { pkgs, ... }: {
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
  flake.modules.nixos.fcitx5 = { pkgs, ... }: {
    i18n = {
      inputMethod = {
        enable = true;
        type = "fcitx5";
        fcitx5 = {
          waylandFrontend = true;
          addons = with pkgs; [ fcitx5-bamboo ];
        };
      };
    };
  };

}
