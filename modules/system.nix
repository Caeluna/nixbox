{ username, ... }:
{
  # Machine-level settings every host shares
  flake.modules.nixos.system =
    { pkgs, lib, ... }:
    {
      # Nix
      nix.settings.experimental-features = [
        "nix-command"
        "flakes"
      ];
      # Enable un-free apps
      nixpkgs.config.allowUnfree = true;

      # Boot
      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;
      # latest kernel
      boot.kernelPackages = pkgs.linuxPackages_latest;

      # Network and firewall policy.
      networking = {
        networkmanager.enable = true;
        firewall = {
          enable = true;
          allowedTCPPorts = [
            3000
            21118 # rustdesk direct IP
          ];
        };
      };
      users.users.${username}.extraGroups = [ "networkmanager" ];

      # Device services
      hardware.bluetooth = {
        enable = true;
        powerOnBoot = true;
      };
      # Enable OpenGL/Vulkan(Mesa)
      hardware.graphics.enable = true;
      # Firmware for Wifi/Bluetooth and GPU
      hardware.enableRedistributableFirmware = true;
      #Print service
      services.printing.enable = true;

      # Locale and Vietnamese input method
      time.timeZone = "Asia/Ho_Chi_Minh";
      i18n = {
        defaultLocale = "en_US.UTF-8";
        inputMethod = {
          enable = true;
          type = "fcitx5";
          fcitx5 = {
            waylandFrontend = true;
            addons = with pkgs; [
              fcitx5-bamboo
            ];
          };
        };
      };

      # Audio
      services.pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
      };
      security.rtkit.enable = true;

      # Zram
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

      # dconf
      programs.dconf.enable = true;

      # Running foreign binaries: AppImage and nix-ld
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
          curl
        ];
      };
    };

  flake.modules.nixos.intel-graphics = { pkgs, ... }: {
    hardware.graphics.extraPackages = [ pkgs.intel-media-driver ];
  };

}
