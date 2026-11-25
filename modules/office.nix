{ username, inputs, ... }: {
  flake.modules.nixos.office = { pkgs, ... }: {
    home-manager.users.${username} = {
      imports = [
        inputs.zen-browser.homeModules.default
        inputs.helium-browser.homeModules.default
      ];
      home.packages = with pkgs; [
        onlyoffice-desktopeditors
        dropbox
        inkscape
        gimp
        zathura
        imv
      ];
      programs = {
        helium.enable = true;
        zen-browser.enable = true;
      };
    };
  };
  flake.modules.nixos.syncthing = { ... }: {
    networking.firewall = {
      allowedTCPPorts = [ 22000 ];
      allowedUDPPorts = [
        22000
        21027
      ];
    };

    home-manager.users.neo.services.syncthing = {
      enable = true;
      overrideDevices = true; # thiết bị thêm tay trên GUI sẽ bị xoá
      overrideFolders = true; # thư mục thêm tay trên GUI sẽ bị xoá

      settings = {
        devices = {
          ws.id = "AKP46RR-2Z4T3C7-XIPNIH6-ITM4DPQ-IQWNUWU-4RO27GN-4FFSEQT-RBROOAH";
          ms.id = "ID-CUA-MS";
        };

        folders = {
          "documents" = {
            path = "/home/neo/Documents";
            devices = [
              "ws"
              "ms"
            ];
          };
          "pictures" = {
            path = "/home/neo/Pictures";
            devices = [
              "ws"
              "ms"
            ];
          };
        };

        options = {
          urAccepted = -1; # tắt usage reporting
        };
      };
    };
  };
}
