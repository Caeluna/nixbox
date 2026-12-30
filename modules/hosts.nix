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
      disko-btrfs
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
      fcitx5
      fonts
      syncthing
      dropbox
    ];
    boot.kernelPackages = pkgs.linuxPackages_latest;
  };
  flake.modules.nixos.server = {
    imports = with config.flake.modules.nixos; [
      base
      cli-server
      openssh
    ];
  };
  flake.modules.nixos.ws = {
    imports = with config.flake.modules.nixos; [
      workstation
      amd-graphics
      gaming
      ollama
      filen-sync
      ws-printing
      data-disk
    ];
  };

  flake.modules.nixos.ms = {
    imports = with config.flake.modules.nixos; [
      workstation
      intel-graphics
      ms-printing
    ];
  };
  flake.modules.nixos.pi = {
    imports = with config.flake.modules.nixos; [
      server
      rustdesk-server
    ];
  };
  flake.modules.nixos.trudy = {
    imports = with config.flake.modules.nixos; [
      disko-btrfs
      systemd-boot
      server
      opencloud
    ];
  };
}
