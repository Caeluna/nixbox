{ username, ... }:

{
  flake.modules.nixos.cli-server = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      tmux
      foot.terminfo
      ghostty.terminfo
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
        ghostty.enable = true;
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
        yazi = {
          enable = true;
          plugins = {
            mount = pkgs.yaziPlugins.mount;
          };
          keymap.mgr.prepend_keymap = [
            {
              on = [
                "M"
                "M"
              ];
              run = "plugin mount";
              desc = "Disk list (plugin)";
            }
            {
              on = [
                "M"
                "m"
              ];
              run = "shell --block -- udiskie-mount -a";
              desc = "Mount all";
            }
            {
              on = [
                "M"
                "u"
              ];
              run = [
                ''shell --block -- dir=$(findmnt -no TARGET -T .); case "$dir" in /run/media/*) dev=$(findmnt -no SOURCE "$dir"); cd / && udisksctl unmount -b "$dev" || { echo "Unmount lỗi"; read -r _; } ;; *) echo "Không ở trong ổ ngoài"; read -r _ ;; esac''
                "cd ~"
              ];
              desc = "Unmount this disk";
            }
            {
              on = [
                "M"
                "e"
              ];
              run = [
                ''shell --block -- dir=$(findmnt -no TARGET -T .); case "$dir" in /run/media/*) dev=$(findmnt -no SOURCE "$dir"); disk=$(lsblk -no PKNAME "$dev" | head -n1); cd / && udisksctl unmount -b "$dev" && udisksctl power-off -b "/dev/''${disk:-$dev}" || { echo "Eject lỗi"; read -r _; } ;; *) echo "Không ở trong ổ ngoài"; read -r _ ;; esac''
                "cd ~"
              ];
              desc = "Eject this disk";
            }
          ];
        };
      };
    };
  };
}
