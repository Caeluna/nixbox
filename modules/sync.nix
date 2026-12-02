{ username, ... }: {
  flake.modules.nixos.filen-sync = { ... }: {
    home-manager.users.${username}.systemd.user.services.filen-sync = {
      Unit = {
        Description = "Filen Cloud Sync";
      };
      Service = {
        Type = "simple";
        ExecStart = builtins.concatStringsSep " " [
          "%h/.local/bin/filen"
          "sync"
          "%h/Documents:localBackup:/Documents"
          "%h/Pictures:localBackup:/Pictures"
          "--continuous"
        ];
        Restart = "on-failure";
        RestartSec = "15s";
      };
      Install.WantedBy = [ "default.target" ];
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

    home-manager.users.${username}.services.syncthing = {
      enable = true;
      overrideDevices = true; # thiết bị thêm tay trên GUI sẽ bị xoá
      overrideFolders = true; # thư mục thêm tay trên GUI sẽ bị xoá

      settings = {
        devices = {
          ms.id = "AKP46RR-2Z4T3C7-XIPNIH6-ITM4DPQ-IQWNUWU-4RO27GN-4FFSEQT-RBROOAH";
          ws.id = "2PZXX4D-Q3CIQG6-DYVJX2X-O3QAK5Z-SY7LASC-Y2QM2HN-TYPAP46-ET2R6QZ";
        };

        folders = {
          "documents" = {
            path = "/home/${username}/Documents";
            devices = [
              "ws"
              "ms"
            ];
          };
          "pictures" = {
            path = "/home/${username}/Pictures";
            devices = [
              "ws"
              "ms"
            ];
          };
          "data" = {
            path = "/home/${username}/Data";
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
  flake.modules.nixos.dropbox = _: {
    networking.firewall = {
      allowedTCPPorts = [ 17500 ];
      allowedUDPPorts = [ 17500 ];
    };
    home-manager.users.${username} = { config, pkgs, ... }: {
      services.dropbox = {
        enable = true;
        path = "${config.home.homeDirectory}/Dropbox";
      };
      home.packages = [
        (pkgs.writeShellScriptBin "dropbox" ''
          HOME="${config.home.homeDirectory}/.dropbox-hm" exec ${pkgs.dropbox-cli}/bin/dropbox "$@"
        '')
      ];
    };
  };

  flake.modules.nixos.dropbox_clean = _: {
    networking.firewall = {
      allowedTCPPorts = [ 17500 ];
      allowedUDPPorts = [ 17500 ];
    };

    home-manager.users.${username} =
      { config, pkgs, ... }:
      let
        dropboxHome = "${config.xdg.dataHome}/dropbox";
      in
      {
        services.dropbox = {
          enable = true;
          path = "${config.home.homeDirectory}/Dropbox";
        };

        systemd.user.services.dropbox.Service = {
          Environment = [ "HOME=${dropboxHome}" ];
          ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p ${dropboxHome}";
        };
        #dropbox-cli
        home.packages = [
          (pkgs.writeShellScriptBin "dropbox" ''
            HOME="${dropboxHome}" exec ${pkgs.dropbox-cli}/bin/dropbox "$@"
          '')
        ];
      };
  };
}
