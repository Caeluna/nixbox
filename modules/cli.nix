{ username, ... }:

{
  flake.modules.nixos.cli-server = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      tmux
      foot.terminfo
      kitty.terminfo
    ];
  };

  flake.modules.nixos.cli = { pkgs, ... }: {
    programs.fish.enable = true;
    users.users.${username}.shell = pkgs.fish;
    home-manager.users.${username} = {
      home.packages = with pkgs; [
        unar
        fastfetch
        btop
        kitty
        jq
        ripgrep
        fd
        lazygit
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
        fish = {
          enable = true;
          shellAliases = {
            ndg = "sudo nix-env --profile /nix/var/nix/profiles/system --delete-generations";
            ncg = "sudo nix-collect-garbage";
          };
          interactiveShellInit = "set fish_greeting";
        };
        foot.enable = true;
        eza = {
          enable = true;
          enableFishIntegration = true;
          icons = "auto";
          git = true;
          extraOptions = [
            "--group-directories-first"
            "--header"
          ];
        };
        bat = {
          enable = true;
          config = {
            theme = "base16-256";
            pager = "less -FR";
          };
        };
        fzf = {
          enable = true;
          enableFishIntegration = true;
        };
        zoxide = {
          enable = true;
          enableFishIntegration = true;
        };
        starship = {
          enable = true;
          enableFishIntegration = true;
        };
        yazi.enable = true;
      };
    };
  };
}
