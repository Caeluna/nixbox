{ username, ... }:
{
  flake.modules.nixos.dev = { pkgs, ... }: {
    home-manager.users.${username} = {
      home.packages = with pkgs; [
        nixd
        nixfmt
        nodejs
      ];
      programs = {
        git = {
          enable = true;
          settings = {
            user = {
              name = "Caeluna";
              email = "224173892+Caeluna@users.noreply.github.com";
            };
            init.defaultBranch = "main";
            push.autoSetupRemote = true;
            pull.rebase = false;
            fetch.prune = true;
            merge.conflictstyle = "zdiff3";
            core.editor = "nvim";
          };
        };
        codex.enable = true;
        zed-editor.enable = true;
        helix.enable = true;
        neovim = {
          enable = true;
          defaultEditor = true;
          viAlias = true;
          vimAlias = true;
          sideloadInitLua = true;
          extraPackages = with pkgs; [
            nixd # Nix LSP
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
            ayu-theme
            ayu-vim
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
  };
}
