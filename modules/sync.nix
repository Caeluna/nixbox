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

  flake.modules.nixos.syncthing = { config, ... }: {
    sops.secrets = {
      syncthing-key = {
        sopsFile = ../secrets/syncthing.yaml;
        key = "${config.networking.hostName}/key";
        owner = username;
        restartUnits = [ "syncthing.service" ];
      };
      syncthing-cert = {
        sopsFile = ../secrets/syncthing.yaml;
        key = "${config.networking.hostName}/cert";
        owner = username;
        restartUnits = [ "syncthing.service" ];
      };
    };

    services.syncthing = {
      enable = true;
      user = username;
      group = "users";
      dataDir = "/home/${username}";
      configDir = "/home/${username}/.local/state/syncthing";
      openDefaultPorts = true; # 22000/tcp+udp, 21027/udp

      key = config.sops.secrets.syncthing-key.path;
      cert = config.sops.secrets.syncthing-cert.path;

      overrideDevices = false;
      overrideFolders = false;

      settings = {
        devices = {
          ms.id = "AKP46RR-2Z4T3C7-XIPNIH6-ITM4DPQ-IQWNUWU-4RO27GN-4FFSEQT-RBROOAH";
          ws.id = "2PZXX4D-Q3CIQG6-DYVJX2X-O3QAK5Z-SY7LASC-Y2QM2HN-TYPAP46-ET2R6QZ";
          wm.id = "RKP3M77-3XFWUFP-2FU5IE2-ANL7A7C-6YHL5N4-AAHN6HC-VMSGLT6-K2PFPQG";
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
              "wm"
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
          urAccepted = -1; # Disable usage reporting
        };
      };
    };
  };
  flake.modules.nixos.dropbox = _: {
    networking.firewall = {
      allowedTCPPorts = [ 17500 ];
      allowedUDPPorts = [ 17500 ];
    };
    home-manager.users.${username} = { config, lib, ... }: {
      services.dropbox = {
        enable = true;
        path = "${config.home.homeDirectory}/Dropbox";
      };
      systemd.user.services.dropbox = {
        Unit = {
          After = [ "graphical-session.target" ];
          PartOf = [ "graphical-session.target" ];
        };
        Service.Environment = lib.mkAfter [ "DISPLAY=:0" ];
        Install.WantedBy = lib.mkForce [ "graphical-session.target" ];
      };
      home.shellAliases.dropbox = "env HOME=$HOME/.dropbox-hm dropbox";
    };
  };
}
