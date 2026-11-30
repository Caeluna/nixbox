{
  flake.modules.nixos.rustdesk-server = { ... }: {
    services.rustdesk-server = {
      enable = true;
      openFirewall = true;
      signal = {
        relayHosts = [ "wm.wheelhousemaris.com" ];
        extraArgs = [
          "-k"
          "_"
        ];
      };
      relay = {
        extraArgs = [
          "-k"
          "_"
        ];
      };
    };
  };
}
