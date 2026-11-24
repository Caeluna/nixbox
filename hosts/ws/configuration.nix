{ username, inputs, ... }:
let
  inherit (inputs.self) modules;
in
{
  imports = [
    ./hardware-configuration.nix
    modules.nixos.base
    modules.nixos.intel-graphics
    modules.nixos.gaming
    modules.nixos.ollama
  ];
  networking.hostName = "ws";
  system.stateVersion = "26.05";
  home-manager.users.${username} = {
    home.stateVersion = "26.05";
  };
}
