{ inputs, config, ... }:
let
  username = "neo";
in
{
  # Account name shared by every flake-parts module via `{ username, ... }:`
  _module.args.username = username;

  # The account itself, plus Home Manager running inside NixOS
  flake.modules.nixos.user =
    { pkgs, ... }:
    {
      imports = [ inputs.home-manager.nixosModules.home-manager ];

      # Login account and privileges
      users.users.${username} = {
        isNormalUser = true;
        description = "Neo";
        extraGroups = [ "wheel" ];
        shell = pkgs.fish;
      };
      programs.fish.enable = true;

      # One Home Manager environment per user
      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        users.${username}.imports = [ config.flake.modules.homeManager.base ];
      };
    };

  # What the user's home contains on every machine; hosts add extras.
  flake.modules.homeManager.base = {
    imports = with config.flake.modules.homeManager; [
      dotfiles
      desktop
      shell
      dev
      office
      admin
      removable-storage
      flatpak
      winapps
      filen-sync
    ];
  };
}
