{ config, username, ... }:
{
  flake.modules.nixos.base = { pkgs, lib, ... }: {
    imports = [ config.flake.modules.nixos.user ];
    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
    time.timeZone = "Asia/Ho_Chi_Minh";
    i18n.defaultLocale = "en_US.UTF-8";
    networking = {
      networkmanager.enable = true;
      networkmanager.wifi.backend = "iwd";
      firewall.enable = true;
    };
    users.users.${username}.extraGroups = [ "networkmanager" ];
    zramSwap = {
      enable = lib.mkDefault true;
      algorithm = lib.mkDefault "zstd";
      memoryPercent = lib.mkDefault 50;
      priority = lib.mkDefault 100;
    };
    boot.kernel.sysctl = {
      "vm.swappiness" = lib.mkDefault 180;
      "vm.page-cluster" = lib.mkDefault 0;
      "vm.watermark_boost_factor" = lib.mkDefault 0;
      "vm.watermark_scale_factor" = lib.mkDefault 125;
    };
    nixpkgs.config.allowUnfree = true;
    programs.nix-ld = {
      enable = true;
      libraries = with pkgs; [
        stdenv.cc.cc
        zlib
        openssl
      ];
    };
    hardware.enableRedistributableFirmware = true;
  };
  flake.modules.nixos.systemd-boot = { ... }: {
    boot.loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };
  };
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
  flake.modules.nixos.appimage = { ... }: {
    programs.appimage = {
      enable = true;
      binfmt = true;
    };
  };
  flake.modules.nixos.intel-graphics = { pkgs, ... }: {
    hardware.graphics.enable = true;
    hardware.graphics.extraPackages = [ pkgs.intel-media-driver ];
  };
  flake.modules.nixos.amd-graphics = { ... }: {
    hardware.graphics.enable = true;
  };
}
