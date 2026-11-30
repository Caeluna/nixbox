{
  flake.modules.nixos.rustdesk-server = { ... }: {
    services.rustdesk-server = {
      enable = true;
      signal = {
        relayHosts = [ "wm.wheelhousemaris.com" ];
        extraArgs = [
          "-k"
          "_"
        ];
        relay.extraArgs = [
          "-k"
          "_"
        ];
      };
    };
    networking.firewall = {
      allowedTCPPorts = [
        21115
        21116
        21117
      ];
      allowedUDPPorts = [ 21116 ];
    };
  };
}
