{ inputs, username, ... }:
let
  inherit (inputs.self) modules;
in
{
  imports = [
    ./hardware-configuration.nix
    modules.nixos.base
    modules.nixos.gaming
    modules.nixos.ai
  ];

  networking.hostName = "ws";
  system.stateVersion = "26.05";

  home-manager.users.${username} = {
    imports = [
      modules.homeManager.dev-web
    ];
    home.stateVersion = "26.05";
  };
}
