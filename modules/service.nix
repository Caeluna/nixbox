{ username, ... }:
{
  # NixOS: keep service run without login
  flake.modules.nixos.filen-sync = {
    users.users.${username}.linger = true;
  };

  # Home Manager: service sync
  flake.modules.homeManager.filen-sync =
    { config, ... }:
    let
      home = config.home.homeDirectory;
    in
    {
      systemd.user.services.filen-sync = {
        Unit = {
          Description = "Filen Cloud Sync";
          After = [ "network-online.target" ];
        };

        Service = {
          Type = "simple";
          ExecStart = builtins.concatStringsSep " " [
            "${home}/.local/bin/filen"
            "sync"
            "${home}/Documents/TechDoc:/Documents/TechDoc"
            "${home}/Pictures:/Pictures"
            "--continuous"
          ];
          Restart = "on-failure";
          RestartSec = "15s";
        };

        Install.WantedBy = [ "default.target" ];
      };
    };
}
