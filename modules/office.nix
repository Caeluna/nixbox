{ username, inputs, ... }: {
  flake.modules.nixos.office = { pkgs, ... }: {
    home-manager.users.${username} = {
      imports = [
        inputs.zen-browser.homeModules.default
        inputs.helium-browser.homeModules.default
      ];
      home.packages = with pkgs; [
        onlyoffice-desktopeditors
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
