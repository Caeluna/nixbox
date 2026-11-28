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
    inputs.disko.nixosModules.disko
    ./disk-config.nix
    ./hardware-configuration.nix
    modules.nixos.core
    modules.nixos.server
  ];

  networking.hostName = "trudy";
  boot.kernelParams = [
    "console=tty1"
    "console=ttyAMA0,115200" # serial console OCI (ARM)
  ];

  system.stateVersion = "26.05";
  home-manager.users.${username} = {
    home.stateVersion = "26.05";
  };
}
