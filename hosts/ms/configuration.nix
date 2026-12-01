{ inputs, username, ... }:
let
  inherit (inputs.self) modules;
in
{
  imports = [
    ./hardware-configuration.nix
    modules.nixos.workstation
    modules.nixos.disko-btrfs
    modules.nixos.intel-graphics
  ];
  disko.devices.disk.main.device = "/dev/disk/by-id/nvme-KINGSTON_SNV3S500G_50026B7283A4DB47";
  networking.hostName = "ms";
  system.stateVersion = "26.05";

  home-manager.users.${username} = {
    home.stateVersion = "26.05";
  };

  # Set charge threshold 1 time when start
  systemd.services.battery-threshold = {
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      echo 70 > /sys/class/power_supply/BAT0/charge_control_start_threshold
      echo 80 > /sys/class/power_supply/BAT0/charge_control_end_threshold
    '';
  };

  #enable fprintd and disable it at sudo and login
  #services.fprintd.enable = true;
  #services.fwupd.enable = true;
  #security.pam.services.sudo.fprintAuth = false;
  #security.pam.services.login.fprintAuth = false;
}
