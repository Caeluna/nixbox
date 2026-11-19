{
  flake.modules.homeManager.dev =
    { pkgs, ... }:
    {
      # Configs live in the repo and are linked into ~/.config (see user.nix)
      dotfiles.apps = [
        "zed"
        "nvim"
      ];

      programs = {
        git = {
          enable = true;
          settings.user = {
            name = "Neo";
            email = "wheelhousemaris@gmail.com";
          };
        };
        zed-editor.enable = true;
        neovim = {
          enable = true;
          defaultEditor = true;
          viAlias = true;
          vimAlias = true;
          sideloadInitLua = true;
          extraPackages = with pkgs; [
            nil # Nix LSP
            nixfmt
            lua-language-server
            typescript-language-server
            vscode-langservers-extracted # html, css, json
            tailwindcss-language-server
            ripgrep # telescope live_grep
            fd
          ];
          plugins = with pkgs.vimPlugins; [
            catppuccin-nvim
            nvim-web-devicons
            lualine-nvim
            telescope-nvim
            plenary-nvim
            nvim-treesitter.withAllGrammars
            nvim-lspconfig
            blink-cmp
            conform-nvim
            gitsigns-nvim
            oil-nvim
            which-key-nvim
            nvim-autopairs
          ];
        };
      };
    };

  # Web development (only on hosts that import it)
  flake.modules.homeManager.dev-web =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        nodejs
        pnpm
      ];
    };
}
