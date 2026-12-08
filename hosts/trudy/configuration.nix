{
  inputs,
  username,
  modulesPath,
  ...
}:
let
  inherit (inputs.self) modules;
in
{
  imports = [
    (modulesPath + "/profiles/qemu-guest.nix") # driver virtio cho initrd
    ./hardware-configuration.nix
    modules.nixos.disko-btrfs
    modules.nixos.systemd-boot
    modules.nixos.base
    modules.nixos.cli-server
    modules.nixos.openssh
    modules.nixos.opencloud

  ];

  networking.hostName = "trudy";
  disko.devices.disk.main.device = "/dev/sda"; # kiểm tra bằng lsblk trước khi cài
  boot.kernelParams = [
    "console=tty1"
    "console=ttyAMA0,115200" # serial console OCI (ARM)
  ];

  system.stateVersion = "26.05";
  home-manager.users.${username} = {
    home.stateVersion = "26.05";
  };
}
