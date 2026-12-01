{ username, inputs, ... }:
let
  inherit (inputs.self) modules;
in
{
  imports = [
    ./hardware-configuration.nix
    modules.nixos.workstation
    modules.nixos.disko-btrfs
    modules.nixos.amd-graphics
    modules.nixos.gaming
    modules.nixos.ollama
    modules.nixos.filen-sync
  ];
  networking.hostName = "ws";
  disko.devices.disk.main.device = "/dev/disk/by-id/nvme-WDC_PC_SN730_SDBQNTY-512G-1001_2134BN451902";
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ]; # build image cho pi4
  system.stateVersion = "26.05";
  home-manager.users.${username} = {
    home.stateVersion = "26.05";
  };
}
