{ inputs, ... }:
{
  # Layout GPT + ESP + btrfs. Host phải tự đặt disko.devices.disk.main.device
  flake.modules.nixos.disko-btrfs = {
    imports = [ inputs.disko.nixosModules.disko ];

    disko.devices.disk.main = {
      type = "disk";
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
              subvolumes = {
                "@".mountpoint = "/";
                "@home".mountpoint = "/home";
                "@nix".mountpoint = "/nix";
                "@swap".mountpoint = "/swap";
                "@vms".mountpoint = "/var/lib/libvirt/images";
              };
            };
          };
        };
      };
    };
  };
}
