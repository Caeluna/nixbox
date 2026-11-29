{ username, ... }:
{
  flake.modules.nixos.nix = { ... }: {
    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
    nix.settings.trusted-users = [
      "root"
      "${username}"
    ];
  };
  flake.modules.nixos.boot = { pkgs, ... }: {
    boot.loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };
    # latest kernel
    boot.kernelPackages = pkgs.linuxPackages_latest;
  };
  flake.modules.nixos.networking = { ... }: {
    networking = {
      networkmanager.enable = true;
      firewall.enable = true;
    };
    users.users.${username}.extraGroups = [ "networkmanager" ];
  };
  flake.modules.nixos.bluetooth = { ... }: {
    hardware.bluetooth = {
      enable = true;
      powerOnBoot = true;
    };
    # Firmware for Wifi/Bluetooth and GPU
    hardware.enableRedistributableFirmware = true;
  };
  flake.modules.nixos.zram = { lib, ... }: {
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
  };
  flake.modules.nixos.audio = { ... }: {
    hardware.bluetooth.settings.General.ControllerMode = "bredr";
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };
    security.rtkit.enable = true;
  };
  flake.modules.nixos.fcitx5 = { pkgs, ... }: {
    i18n = {
      defaultLocale = "en_US.UTF-8";
      inputMethod = {
        enable = true;
        type = "fcitx5";
        fcitx5 = {
          waylandFrontend = true;
          addons = with pkgs; [ fcitx5-bamboo ];
        };
      };
    };
  };
  flake.modules.nixos.foreign-binaries = { pkgs, ... }: {
    nixpkgs.config.allowUnfree = true;
    programs.appimage = {
      enable = true;
      binfmt = true;
    };
    programs.nix-ld = {
      enable = true;
      libraries = with pkgs; [
        stdenv.cc.cc
        zlib
        openssl
      ];
    };
  };
  flake.modules.nixos.printing = { ... }: {
    services.printing.enable = true;
  };
  flake.modules.nixos.locale = { ... }: {
    time.timeZone = "Asia/Ho_Chi_Minh";
  };
  flake.modules.nixos.intel-graphics = { pkgs, ... }: {
    hardware.graphics.enable = true;
    hardware.graphics.extraPackages = [ pkgs.intel-media-driver ];
  };
  flake.modules.nixos.amd-graphics = { ... }: {
    hardware.graphics.enable = true;
  };
}
