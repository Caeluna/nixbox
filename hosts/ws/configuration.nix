{ username, inputs, ... }:
let
  inherit (inputs.self) modules;
in
{
  imports = [
    ./hardware-configuration.nix
    modules.nixos.workstation
    modules.nixos.amd-graphics
    modules.nixos.gaming
    modules.nixos.ollama
    modules.nixos.filen-sync
  ];
  networking.hostName = "ws";
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ]; # build image cho pi4
  system.stateVersion = "26.05";
  home-manager.users.${username} = {
    home.stateVersion = "26.05";
  };
}
