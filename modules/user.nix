{ inputs, config, ... }:
let
  username = "neo";
in
{
  # Account name shared by every flake-parts module via `{ username, ... }:`
  _module.args.username = username;

  # The account itself, plus Home Manager running inside NixOS
  flake.modules.nixos.user =
    { pkgs, ... }:
    {
      imports = [ inputs.home-manager.nixosModules.home-manager ];

      # Login account and privileges
      users.users.${username} = {
        isNormalUser = true;
        description = "Neo";
        extraGroups = [ "wheel" ];
        shell = pkgs.fish;
      };
      programs.fish.enable = true;

      # One Home Manager environment per user
      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        users.${username}.imports = [ config.flake.modules.homeManager.base ];
      };
    };

  flake.modules.homeManager.dotfiles =
    { config, lib, ... }:
    {
      options.dotfiles = {
        dir = lib.mkOption {
          type = lib.types.str;
          default = "${config.home.homeDirectory}/nixbox/config";
          description = "Absolute path of the checked-out directory holding the app configs.";
        };
        apps = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Apps whose ~/.config/<name> is a symlink to <dir>/<name>.";
        };
      };

      config.xdg.configFile = lib.genAttrs config.dotfiles.apps (app: {
        source = config.lib.file.mkOutOfStoreSymlink "${config.dotfiles.dir}/${app}";
      });
    };

  # What the user's home contains on every machine; hosts add extras.
  flake.modules.homeManager.base = {
    imports = with config.flake.modules.homeManager; [
      dotfiles
      desktop
      shell
      dev
      office
      admin
      removable-storage
      flatpak
    ];
  };
}
