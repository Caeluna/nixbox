{ username, inputs, ... }:
{
  flake.modules.nixos.flatpak = { ... }: {
    services.flatpak.enable = true;
    home-manager.users.${username} = {
      imports = [ inputs.nix-flatpak.homeManagerModules.nix-flatpak ];
      services.flatpak = {
        enable = true;
        packages = [
          "com.tencent.WeChat"
          "com.rtosta.zapzap"
        ];
        update.auto = {
          enable = true;
          onCalendar = "weekly";
        };
      };
    };
  };
}
