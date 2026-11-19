{ inputs, ... }:
{
  flake.modules.homeManager.office =
    { pkgs, ... }:
    {
      imports = [
        inputs.zen-browser.homeModules.default
        inputs.helium-browser.homeModules.default
      ];

      # Documents, cloud storage, graphics, PDF and image viewers
      home.packages = with pkgs; [
        onlyoffice-desktopeditors
        dropbox
        inkscape
        gimp
        zathura
        imv
      ];

      # Web browsers
      programs = {
        helium.enable = true;
        zen-browser.enable = true;
      };
    };
}
