{ inputs, ... }:
let
  username = "neo";
in
{
  # Account name shared by every flake-parts module via `{ username, ... }:`
  _module.args.username = username;

  flake.modules.nixos.user = { pkgs, ... }: {
    imports = [ inputs.home-manager.nixosModules.home-manager ];
    users.users.${username} = {
      isNormalUser = true;
      description = "Neo";
      extraGroups = [ "wheel" ];
      shell = pkgs.fish;
      linger = true;
    };
    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
    };
  };
}
