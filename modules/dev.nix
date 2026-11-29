{ username, ... }:
{
  flake.modules.nixos.dev = { pkgs, ... }: {
    home-manager.users.${username} = {
      home.packages = with pkgs; [
        # runtime
        nodejs
        pnpm

        # Nix
        nixd
        nixfmt
        statix
        deadnix
        # Lua
        lua-language-server
        stylua

        # Web / Next.js
        vtsls # Neovim (LazyVim), Zed
        typescript-language-server # Helix mặc định dùng
        vscode-langservers-extracted # html, css, json, eslint
        tailwindcss-language-server
        prettier

        # công cụ cho editor
        ripgrep
        fd
        lazygit
      ];

      programs = {
        codex.enable = true;
        zed-editor.enable = true;
        neovim = {
          enable = true;
          defaultEditor = true;
          viAlias = true;
          vimAlias = true;
          sideloadInitLua = true;
          extraPackages = with pkgs; [
            curl
            gcc
            tree-sitter
          ];
        };
      };
    };
  };
}
