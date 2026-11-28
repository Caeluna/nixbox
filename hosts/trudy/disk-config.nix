{
  disko.devices.disk.main = {
    type = "disk";
    device = "/dev/sda"; # kiểm tra bằng lsblk trên VM trước khi cài
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          size = "1G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };
        root = {
          size = "100%";
          content = {
            type = "btrfs";
            extraArgs = [ "-f" ];
            # compress/noatime và swapfile do module btrfs đảm nhận
            subvolumes = {
              "@".mountpoint = "/";
              "@home".mountpoint = "/home";
              "@nix".mountpoint = "/nix";
              "@swap".mountpoint = "/swap";
            };
          };
        };
      };
    };
  };
}
