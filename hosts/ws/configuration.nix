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
  # Ổ sẽ bị XOÁ khi chạy disko: thay bằng đường dẫn thật trong /dev/disk/by-id/
  disko.devices.disk.main.device = "/dev/disk/by-id/nvme-CHANGE_ME";
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ]; # build image cho pi4
  system.stateVersion = "26.05";
  home-manager.users.${username} = {
    home.stateVersion = "26.05";
  };
}
