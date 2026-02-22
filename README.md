# nixos-config

My NixOS system configuration using Nix flakes and home-manager for fully declarative system and user-level management.

## Structure

```
flake.nix                 # Flake inputs (nixpkgs unstable, home-manager)
configuration.nix         # System config: packages, services, users, boot
hardware-configuration.nix # Auto-generated hardware config (do not edit)
home.nix                  # Home-manager: user packages, dotfiles, services
nvim.nix                  # Neovim with LazyVim, all plugins managed by Nix
ollama-latest.nix         # Custom derivation for latest Ollama
superfile-latest.nix      # Custom derivation for latest Superfile
.config/fish/config.fish  # Fish shell: vi bindings, aliases, superfile wrapper
```

## Features

### Neovim

- LazyVim framework with all plugins managed declaratively by Nix
- Mason disabled — LSP servers installed via Nix (lua-language-server, etc.)
- Treesitter with Nix-managed parsers (no auto-install)
- Telescope with fzf-native for fuzzy finding
- GitHub Copilot for inline completions
- Catppuccin theme with transparent backgrounds
- Jupyter notebook support via molten.nvim, jupytext.nvim, and image.nvim
- OSC 52 clipboard integration for yank over SSH

### System Tools

- Git and GitHub CLI (gh)
- Claude Code and Codex for AI-assisted development
- Node.js, Rust (rustup), and Python 3 (with pynvim, jupyter-client, jupytext)
- Fish shell with vi key bindings and Starship prompt
- Zoxide for smart directory navigation
- Superfile for terminal file management
- Ripgrep, fzf, jq, eza for searching and utilities
- Ollama for local LLM inference
- OpenRGB for hardware lighting control (all RGB off on boot)
- Ghostty terminal emulator

### Services

- **OpenSSH** — remote access
- **Tailscale** — secure networking (trusted firewall interface)
- **Syncthing** — ObsidianVault file sync
- **Ollama** — local LLM runtime
- **OpenRGB** — turns off all RGB lighting on boot
- **obsidian-sync** — user systemd timer that auto-commits and pushes ObsidianVault every 10 minutes

### System

- Systemd-boot (EFI)
- Zram swap (50% of RAM)
- Firewall enabled with Syncthing ports open (TCP 22000, UDP 22000/21027)
- Passwordless sudo for the `gradient` user
- nix-ld enabled for dynamically linked executables

## Setup on a Fresh NixOS Install

### 1. Boot into a minimal NixOS installation

Complete the standard NixOS installer. You should have a working system with networking and a user account.

### 2. Install git (temporarily)

```bash
nix-shell -p git
```

### 3. Clone this repo to your home directory

```bash
cd ~
git clone https://github.com/teddytennant/nixos-config.git temp-config
```

Move the files into your home directory (the flake expects to live at `/home/gradient`):

```bash
shopt -s dotglob
mv temp-config/* ~/
mv temp-config/.git ~/
mv temp-config/.gitignore ~/
rm -r temp-config
```

### 4. Replace the hardware configuration

The `hardware-configuration.nix` in this repo is specific to the original machine. Replace it with your own:

```bash
sudo nixos-generate-config --show-hardware-config > ~/hardware-configuration.nix
```

### 5. Enable flakes (if not already enabled)

If your fresh install doesn't have flakes enabled yet, temporarily enable them:

```bash
export NIX_CONFIG="experimental-features = nix-command flakes"
```

### 6. Build and switch

```bash
sudo nixos-rebuild switch --flake /home/gradient#gradient
```

### 7. Post-install

- Log out and back in (or reboot) to pick up Fish shell and all environment changes
- Run `gh auth login` to authenticate GitHub CLI
- Run `tailscale up` to connect to your Tailscale network
- Neovim plugins are already installed via Nix — just run `nvim`
- Copilot: run `:Copilot auth` inside Neovim to authenticate

## Rebuilding After Changes

```bash
sudo nixos-rebuild switch --flake /home/gradient#gradient
```
