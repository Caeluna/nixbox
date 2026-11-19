{ inputs, username, ... }:
let
  inherit (inputs.self) modules;
in
{
  imports = [
    ./hardware-configuration.nix
    modules.nixos.base
  ];

  networking.hostName = "ms";
  system.stateVersion = "26.05";

  home-manager.users.${username} = {
    home.stateVersion = "26.05";
  };
}
