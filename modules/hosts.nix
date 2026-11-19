{
  inputs,
  config,
  username,
  ...
}:
let
  inherit (inputs.nixpkgs) lib;

  hostsDir = ../hosts;

  # Every directory under hosts/ is a host; hosts/<name>/configuration.nix is its config.
  hostNames = lib.attrNames (
    lib.filterAttrs (_: type: type == "directory") (builtins.readDir hostsDir)
  );
in
{
  flake.nixosConfigurations = lib.genAttrs hostNames (
    name:
    lib.nixosSystem {
      specialArgs = { inherit inputs username; };
      modules = [ (hostsDir + "/${name}/configuration.nix") ];
    }
  );

  # What every machine has; hosts add extras in hosts/<name>/configuration.nix.
  flake.modules.nixos.base = {
    imports = with config.flake.modules.nixos; [
      system
      user
      btrfs
      removable-storage
      desktop
      admin
      virtualization
      flatpak
    ];
  };
}
