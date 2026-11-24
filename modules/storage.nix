{ username, ... }:

{

  # Filesystem tuning for the btrfs layout shared by the hosts
  flake.modules.nixos.btrfs = { lib, ... }: {
    # Add compress and noatime for hardware-configuration
    fileSystems = lib.genAttrs [ "/" "/home" "/nix" "/var/lib/libvirt/images" "/swap" ] (_: {
      options = [
        "compress=zstd"
        "noatime"
      ];
    });
    swapDevices = [
      {
        device = "/swap/swapfile";
        size = 8 * 1024;
      }
    ];
    # Set C flag for VM images
    systemd.tmpfiles.rules = [ "h /var/lib/libvirt/images - - - - =C" ];
  };

  # External drives: filesystems, mounting daemons and the user-level automounter
  flake.modules.nixos.removable-storage = { pkgs, ... }: {
    boot.supportedFilesystems = [
      "ntfs"
      "exfat"
    ];
    services.udisks2.enable = true;
    services.gvfs.enable = true;
    environment.systemPackages = [ pkgs.ntfs3g ];

    home-manager.users.${username}.services.udiskie = {
      enable = true;
      automount = true;
      notify = true;
      tray = "auto";
    };
  };
}
