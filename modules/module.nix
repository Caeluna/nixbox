{ config, ... }: {
  # Phần dùng chung cho mọi máy, không phụ thuộc bootloader hay layout ổ đĩa
  flake.modules.nixos.common = { ... }: {
    imports = with config.flake.modules.nixos; [
      nix
      networking
      zram
      foreign-binaries
      user
      openssh
      cli
      dotfiles
    ];
  };

  flake.modules.nixos.core = { ... }: {
    imports = with config.flake.modules.nixos; [
      common
      boot
      btrfs
    ];
  };

  flake.modules.nixos.base = { ... }: {
    imports = with config.flake.modules.nixos; [
      core
      fonts
      bluetooth
      fcitx5
      locale
      audio
      printing
      admin
      removable-storage
      dev
      umbrielnoctalia
      virtualization
      flatpak
      winapps
      sops
      defaultapps
      office
      syncthing
    ];
  };
}
