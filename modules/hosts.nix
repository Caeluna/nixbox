{ inputs, username, ... }:
let
  inherit (inputs.nixpkgs) lib;

  hostsDir = ../hosts;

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
}
