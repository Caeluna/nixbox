<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:678FE4,100:AB66CC&height=200&section=header&text=nixbox&fontSize=72&fontColor=ffffff&fontAlignY=36&desc=My%20declarative%20NixOS%20universe&descSize=18&descAlignY=58" width="100%" alt="nixbox" />

<img src="assets/icon/nixos.png" width="96" alt="NixOS logo" />

*One flake for my workstation, laptop and cloud VM.*

[![NixOS](https://img.shields.io/badge/NixOS-unstable-5277C3?style=for-the-badge&logo=nixos&logoColor=white)](https://nixos.org)
[![Umbriel](https://img.shields.io/badge/Compositor-Umbriel-678FE4?style=for-the-badge&logo=wayland&logoColor=white)](https://github.com/noctalia-dev/umbriel)
[![Noctalia](https://img.shields.io/badge/Desktop-Noctalia-AB66CC?style=for-the-badge)](https://github.com/noctalia-dev/noctalia)
[![Fish](https://img.shields.io/badge/Shell-Fish-34C534?style=for-the-badge)](https://fishshell.com)
[![Neovim](https://img.shields.io/badge/Editor-Neovim-57A143?style=for-the-badge&logo=neovim&logoColor=white)](https://neovim.io)

[✨ Features](#-features) • [🖥️ Hosts](#️-hosts) • [⌨️ Keybindings](#️-keybindings) • [🚀 Usage](#-usage) • [📦 Install](docs/install.md)

</div>

---

> [!WARNING]
> **This is a personal configuration.** It contains my username, SSH keys, hardware settings and encrypted secrets. Do not apply it as is: read it, then borrow what you need.

---

## ✨ Features

| | |
|---|---|
| 🧩 **Dendritic modules** | Each feature is a `flake.modules.nixos.<name>`, loaded by [import-tree](https://github.com/vic/import-tree) |
| 🔍 **Host discovery** | Every directory in `hosts/` becomes a NixOS configuration |
| 🏠 **Home Manager** | Integrated as a NixOS module |
| 💾 **Declarative disks** | [disko](https://github.com/nix-community/disko) with Btrfs subvolumes |
| ⚡ **Memory and storage** | zram, swapfile and zstd compression |
| 🔐 **Secrets** | [sops-nix](https://github.com/Mic92/sops-nix) with SSH keys |
| 🧹 **Code quality** | nixfmt through treefmt, plus deadnix |

## 🎨 Desktop

| Component | Choice |
|---|---|
| 🪟 Compositor | [Umbriel](https://github.com/noctalia-dev/umbriel) |
| 🌙 Shell and greeter | [Noctalia](https://github.com/noctalia-dev/noctalia) |
| 💻 Terminals | foot, Ghostty |
| 🐟 Command line | Fish, Starship, eza, bat, fzf, zoxide |
| 📝 Editors | Neovim, Helix, Zed |
| 🗂️ File manager | Yazi |
| 🌐 Browsers | Zen, Helium |
| 🇻🇳 Input method | Fcitx5 with Bamboo |

## 🖥️ Hosts

| Host | Machine | System | Modules |
|---|---|---|---|
| 🎮 `ws` | AMD desktop | `x86_64-linux` | `base`, `amd-graphics`, `gaming`, `ollama`, `filen-sync` |
| 💼 `ms` | Intel laptop | `x86_64-linux` | `base`, `intel-graphics` |
| ☁️ `trudy` | Oracle Cloud VM | `aarch64-linux` | `core`, `disko-btrfs` |

- **`core`**: Nix, boot, networking, zram, user, Btrfs, OpenSSH, CLI tools and dotfiles
- **`base`**: `core` plus the desktop environment and daily applications

## ⌨️ Keybindings

Highlights from [`config/umbriel/config.toml`](config/umbriel/config.toml):

| Keys | Action |
|---|---|
| `Mod` | App launcher |
| `Mod` + `Return` | Terminal |
| `Mod` + `Q` | Close window |
| `Mod` + `W` `A` `S` `D` (also `H` `J` `K` `L` or arrows) | Move focus |
| `Mod` + `Shift` + `W` `A` `S` `D` | Move window or column |
| `Mod` + `1`…`9` | Switch workspace |
| `Mod` + `F` | Toggle fullscreen |
| `Mod` + `R` | Cycle window size |
| `Mod` + `` ` `` | Toggle stacking layout and dock |
| `Mod` + `Ctrl` + `S` | Screenshot a region |
| `Print` | Screenshot the full screen |
| `Mod` + `Esc` | Quit session |

## 📁 Structure

```text
nixbox/
├── flake.nix      # Inputs and entry point
├── hosts/         # One directory per machine
├── modules/       # Feature modules (flake-parts)
├── config/        # Dotfiles linked into ~/.config
├── assets/        # Icons and wallpapers
├── secrets/       # sops-encrypted secrets
└── docs/          # Documentation
```

**Conventions:** hosts describe machines, modules provide features, and `hardware-configuration.nix` is never edited by hand.

## 🚀 Usage

> [!IMPORTANT]
> Installing on a new machine? Follow the **[Installation Guide](docs/install.md)**. Some steps erase disks.

The `dotfiles` module expects the repository at `~/nixbox`.

```bash
cd ~/nixbox
sudo nixos-rebuild switch --flake .#<host>
```

| Task | Command |
|---|---|
| Update inputs | `nix flake update` |
| Format | `nix fmt` |
| Run checks | `nix flake check` |
| Evaluate without building | `nix eval --raw .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath` |

Deploy to `trudy` remotely:

```bash
nix run nixpkgs#nixos-rebuild -- switch --flake .#trudy \
  --target-host root@<ip> --build-host root@<ip>
```

<details>
<summary><b>➕ Adding a host</b></summary>
<br>

1. Create `hosts/<name>/configuration.nix`. Import `core` or `base`, then set `networking.hostName`, `system.stateVersion` and `home-manager.users.${username}.home.stateVersion`.
2. For disko, import `disko-btrfs` and set `disko.devices.disk.main.device`.
3. Add `hardware-configuration.nix`. With disko, generate it without filesystems.
4. Run `git add hosts/<name>` and evaluate the host. Flakes only see files tracked by Git.

</details>

## 🔐 Security

- SSH accepts keys only. `root` can also log in with the keys declared in [`modules/admin.nix`](modules/admin.nix).
- Secrets are decrypted with `~/.ssh/id_ed25519`. Recipients are listed in [`secrets/.sops.yaml`](secrets/.sops.yaml).
- This repository is public. Never commit private keys or unencrypted passwords.

## 💜 Acknowledgements

[NixOS](https://nixos.org) · [flake-parts](https://flake.parts) · [import-tree](https://github.com/vic/import-tree) · [Home Manager](https://github.com/nix-community/home-manager) · [disko](https://github.com/nix-community/disko) · [nixos-anywhere](https://github.com/nix-community/nixos-anywhere) · [sops-nix](https://github.com/Mic92/sops-nix)

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:678FE4,100:AB66CC&height=100&section=footer" width="100%" alt="" />
