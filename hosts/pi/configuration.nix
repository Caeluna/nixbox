{
  inputs,
  username,
  lib,
  modulesPath,
  ...
}:
let
  inherit (inputs.self) modules;
in
{
  imports = [
    (modulesPath + "/installer/sd-card/sd-image-aarch64.nix")
    modules.nixos.base
    modules.nixos.cli-server
    modules.nixos.openssh
    modules.nixos.rustdesk-server
  ];

  nixpkgs.hostPlatform = "aarch64-linux";
  networking.hostName = "pi";

  boot.supportedFilesystems.zfs = lib.mkForce false;

  swapDevices = lib.mkForce [ ];

  system.stateVersion = "26.05";
  home-manager.users.${username}.home.stateVersion = "26.05";
}
