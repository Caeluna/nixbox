{ username, ... }: {
  flake.modules.nixos.filen-sync = { ... }: {
    users.users.${username}.linger = true; # NixOS: keep service run without login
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
}
