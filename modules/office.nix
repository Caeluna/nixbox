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
        dropbox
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
}
