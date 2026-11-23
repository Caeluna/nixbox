{ username, ... }:
{
  # Network and system administration tools
  flake.modules.nixos.admin =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        ventoy
        usbutils
        tio
        nmap
        zenmap
      ];

      services.openssh = {
        enable = true;
        settings = {
          PasswordAuthentication = false;
          PermitRootLogin = "no";
        };
      };

      # Allow insecure pkgs
      nixpkgs.config.permittedInsecurePackages = [
        "ventoy-1.1.18"
      ];

      # Wireshark
      programs.wireshark.enable = true;

      # Winbox.
      programs.winbox = {
        enable = true;
        openFirewall = true;
      };

      users.users.${username} = {
        extraGroups = [
          "wireshark"
          "dialout"
        ];
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICAXn2b09CHrPOjHykATQp02vaEUv7T0u5ZFUGthhB+M neo@ws"
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEOl7GqzGeKTTeydYgmJu7kEYAL4s+SPWfVuxGfdID83 neo@ms"
        ];
      };
    };

  # Virtual machines
  flake.modules.nixos.virtualization =
    { pkgs, ... }:
    {
      programs.virt-manager.enable = true;
      virtualisation.libvirtd = {
        enable = true;
        onShutdown = "shutdown";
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

  # Remote support
  flake.modules.homeManager.admin =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.rustdesk-flutter ];
    };
}
