{
  config,
  inputs,
  username,
  ...
}:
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
  flake.modules.nixos.workstation = { pkgs, ... }: {
    imports = with config.flake.modules.nixos; [
      base
      systemd-boot
      bluetooth
      audio
      desktop-un
      appimage
      cli
      dev
      dotfiles
      defaultapps
      admin
      removable-storage
      virtualization
      flatpak
      winapps
      sops
      office
      multimedia
      printing
      fcitx5
      fonts
      syncthing
      dropbox
    ];
    boot.kernelPackages = pkgs.linuxPackages_latest;
  };
}
