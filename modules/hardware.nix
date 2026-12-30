{
  flake.modules.nixos.bluetooth = { ... }: {
    hardware.bluetooth = {
      enable = true;
      powerOnBoot = true;
      settings.General.ControllerMode = "dual";
    };
  };
  flake.modules.nixos.audio = { ... }: {
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };
    security.rtkit.enable = true;
  };
  flake.modules.nixos.intel-graphics = { pkgs, ... }: {
    hardware.graphics.enable = true;
    hardware.graphics.extraPackages = [ pkgs.intel-media-driver ];
  };
  flake.modules.nixos.amd-graphics = { ... }: {
    hardware.graphics.enable = true;
  };
  flake.modules.nixos.data-disk = {
    fileSystems."/mnt/data" = {
      device = "/dev/disk/by-uuid/2113bf41-faf7-4e03-a320-5e01e9b2735c";
      fsType = "btrfs";
      options = [
        "defaults"
        "nofail"
        "noatime"
        "compress=zstd:1"
      ];
    };
  };
}
