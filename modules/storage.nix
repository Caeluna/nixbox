{ username, ... }:

{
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
