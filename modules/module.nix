{ config, ... }: {
  flake.modules.nixos.core = { ... }: {
    imports = with config.flake.modules.nixos; [
      nix
      boot
      networking
      zram
      foreign-binaries
      user
      btrfs
      openssh
      cli
      fonts
      dotfiles
    ];
  };

  flake.modules.nixos.base = { ... }: {
    imports = with config.flake.modules.nixos; [
      core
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
      defaultapps
      office
      syncthing
      filen-sync
    ];
  };
}
