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
    modules.nixos.common
    modules.nixos.openssh
    modules.nixos.rustdesk-server
  ];

  nixpkgs.hostPlatform = "aarch64-linux";
  networking.hostName = "pi";

  # profiles/base.nix bật ZFS; Pi không cần, và ZFS hay làm hỏng build
  boot.supportedFilesystems.zfs = lib.mkForce false;

  hardware.enableRedistributableFirmware = true; # Wi-Fi / Bluetooth
  time.timeZone = "Asia/Ho_Chi_Minh";

  system.stateVersion = "26.05";
  home-manager.users.${username}.home.stateVersion = "26.05";
}
