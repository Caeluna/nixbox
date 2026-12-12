{ username, inputs, ... }:
{
  flake.modules.nixos.virtualization = { pkgs, ... }: {
    systemd.tmpfiles.rules = [
      "d /var/lib/libvirt/images 0711 root root -"
      "h /var/lib/libvirt/images - - - - =C"
    ];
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
  flake.modules.nixos.winapps = { pkgs, ... }: {
    home-manager.users.${username} = { config, ... }: {
      home.packages = with inputs.winapps.packages.${pkgs.stdenv.hostPlatform.system}; [
        winapps
        winapps-launcher
      ];

      sops = {
        secrets."winapps/user".sopsFile = ../secrets/winapps.yaml;
        secrets."winapps/password".sopsFile = ../secrets/winapps.yaml;

        templates."winapps.conf" = {
          path = "${config.xdg.configHome}/winapps/winapps.conf";
          content = ''
            RDP_USER="${config.sops.placeholder."winapps/user"}"
            RDP_PASS="${config.sops.placeholder."winapps/password"}"
            RDP_DOMAIN=""
            RDP_IP=""
            WAFLAVOR="libvirt"
            REMOVABLE_MEDIA="/run/media"
            RDP_SCALE=100
            MULTIMON="false"
            DEBUG="true"
            VM_NAME="w10"
            AUTOPAUSE="on"
            AUTOPAUSE_TIME="300"
          '';
        };
      };
    };
  };
}
