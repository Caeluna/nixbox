{ username, inputs, ... }: {
  flake.modules.nixos.office = { pkgs, ... }: {
    home-manager.users.${username} = {
      imports = [
        inputs.zen-browser.homeModules.default
        inputs.helium-browser.homeModules.default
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
      };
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
  flake.modules.nixos.printing = { ... }: {
    services.printing.enable = true;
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

}
