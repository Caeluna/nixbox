{ username, inputs, ... }:
{
  flake.modules.nixos.admin = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      ventoy
      usbutils
      tio
      nmap
      zenmap
    ];
    # Allow insecure pkgs
    nixpkgs.config.permittedInsecurePackages = [
      "ventoy-1.1.18"
    ];
    programs.wireshark.enable = true;
    programs.winbox = {
      enable = true;
      openFirewall = true;
    };
    users.users.${username} = {
      extraGroups = [
        "wireshark"
        "dialout"
      ];
    };
    networking.firewall.allowedTCPPorts = [ 21118 ];
    home-manager.users.${username} = {
      home.packages = with pkgs; [
        rustdesk-flutter
        wl-clipboard
      ];
    };
  };
  flake.modules.nixos.openssh = { config, ... }: {
    services.openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
        # root chỉ đăng nhập bằng key, dùng để deploy từ xa
        PermitRootLogin = "prohibit-password";
      };
    };
    users.users.root.openssh.authorizedKeys.keys =
      config.users.users.${username}.openssh.authorizedKeys.keys;
    users.users.${username}.openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICAXn2b09CHrPOjHykATQp02vaEUv7T0u5ZFUGthhB+M neo@ws"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEOl7GqzGeKTTeydYgmJu7kEYAL4s+SPWfVuxGfdID83 neo@ms"
    ];
  };
  # Virtual machines
  flake.modules.nixos.virtualization = { pkgs, ... }: {
    # btrfs subvolume @vms for VM images
    fileSystems."/var/lib/libvirt/images".options = [
      "compress=zstd"
      "noatime"
    ];
    # Set C flag for VM images
    systemd.tmpfiles.rules = [ "h /var/lib/libvirt/images - - - - =C" ];
    programs.virt-manager.enable = true;
    virtualisation.libvirtd = {
      enable = true;
      onBoot = "ignore";
      onShutdown = "shutdown";
      shutdownTimeout = 10;
      qemu = {
        package = pkgs.qemu_kvm;
        runAsRoot = true;
        swtpm.enable = true;
        vhostUserPackages = with pkgs; [
          virtiofsd
        ];
      };
    };
    # USB passthrough via SPICE
    virtualisation.spiceUSBRedirection.enable = true;
    users.users.${username}.extraGroups = [
      "libvirtd"
      "kvm"
    ];
  };

  flake.modules.nixos.sops = { config, ... }: {
    imports = [ inputs.sops-nix.nixosModules.sops ];

    sops.age = {
      sshKeyPaths = [ "${config.users.users.${username}.home}/.ssh/id_ed25519" ];
      generateKey = false;
    };

    home-manager.sharedModules = [
      inputs.sops-nix.homeManagerModules.sops
      ({ config, ... }: {
        sops.age.sshKeyPaths = [ "${config.home.homeDirectory}/.ssh/id_ed25519" ];
      })
    ];
  };
}
