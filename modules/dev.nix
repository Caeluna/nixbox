{ username, ... }:
{
  flake.modules.nixos.dev = { pkgs, ... }: {
    home-manager.users.${username} = {
      home.packages = with pkgs; [

        # Nix
        nixd
        nixfmt
        statix
        deadnix
        # Lua
        lua-language-server
        stylua

        # công cụ cho editor
        ripgrep
        fd
        lazygit

        opencode
      ];

      programs = {
        direnv = {
          enable = true;
          nix-direnv.enable = true;
          enableFishIntegration = true;
        };
        zed-editor.enable = true;
        neovim = {
          enable = true;
          defaultEditor = true;
          viAlias = true;
          vimAlias = true;
          sideloadInitLua = true;
          extraPackages = with pkgs; [
            gcc
            tree-sitter
          ];
        };
      };
    };
  };
}
