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

## Setup on a Fresh Machine (From Scratch)

This walks you through everything — from downloading NixOS to a fully working system with this config. Nothing is assumed except a working internet connection.

---

### 1. Download the NixOS ISO

Go to [nixos.org/download](https://nixos.org/download/) and download the **NixOS Minimal ISO image** (under "NixOS: the Linux distribution" → "Minimal ISO image"). Pick the 64-bit Intel/AMD version (`x86_64`).

> **Why minimal?** This config replaces everything the graphical installer would set up anyway. The minimal ISO is smaller and faster.

### 2. Create a bootable USB

Flash the ISO to a USB drive using one of these tools:

| OS | Tool |
|---|---|
| Windows | [Rufus](https://rufus.ie) or [balenaEtcher](https://etcher.balena.io) |
| macOS | [balenaEtcher](https://etcher.balena.io) or `dd` (see below) |
| Linux | [balenaEtcher](https://etcher.balena.io) or `dd` (see below) |

**Using `dd` on macOS/Linux** (replace `/dev/sdX` with your USB device — use `lsblk` on Linux or `diskutil list` on macOS to find it):

```bash
sudo dd if=nixos-minimal-*.iso of=/dev/sdX bs=4M status=progress
sync
```

> **Warning:** Double-check the device name. `dd` will overwrite whatever you point it at with zero confirmation.

### 3. Boot from the USB

1. Plug the USB into the target machine
2. Restart and enter the BIOS/UEFI boot menu (usually by pressing **F12**, **F2**, **Del**, or **Esc** during boot — depends on your motherboard)
3. Select the USB drive as the boot device
4. NixOS will boot into a root terminal

### 4. Connect to the internet

**Wired (ethernet):** Should work automatically. Verify with:

```bash
ping -c 3 nixos.org
```

**Wi-Fi:**

```bash
# List wireless interfaces
iwconfig

# Connect (replace with your network name and password)
wpa_supplicant -B -i wlan0 -c <(wpa_passphrase "YourNetworkName" "YourPassword")
dhcpcd wlan0

# Verify
ping -c 3 nixos.org
```

### 5. Partition and format the disk

> **Warning:** This erases everything on the target disk. Make sure you pick the right one.

Find your disk:

```bash
lsblk
```

Look for your main drive (e.g. `nvme0n1` for NVMe, `sda` for SATA). The examples below use `nvme0n1` — **replace this with your actual disk**.

#### Partition the disk

```bash
# Open the partitioner
parted /dev/nvme0n1 -- mklabel gpt

# Create the EFI boot partition (512MB)
parted /dev/nvme0n1 -- mkpart ESP fat32 1MB 512MB
parted /dev/nvme0n1 -- set 1 esp on

# Create the root partition (rest of the disk)
parted /dev/nvme0n1 -- mkpart primary 512MB 100%
```

#### Format the partitions

```bash
# Format the boot partition as FAT32
mkfs.fat -F 32 -n boot /dev/nvme0n1p1

# Format the root partition as ext4
mkfs.ext4 -L nixos /dev/nvme0n1p2
```

#### Mount the partitions

```bash
mount /dev/disk/by-label/nixos /mnt
mkdir -p /mnt/boot
mount /dev/disk/by-label/boot /mnt/boot
```

### 6. Generate the base NixOS config

```bash
nixos-generate-config --root /mnt
```

This creates `/mnt/etc/nixos/configuration.nix` and `/mnt/etc/nixos/hardware-configuration.nix`. You only need the hardware file — the rest comes from this repo.

### 7. Install a minimal NixOS first

Before cloning this config, you need a basic working system with a user account. Edit the generated config to set up the bare minimum:

```bash
nano /mnt/etc/nixos/configuration.nix
```

Make sure it includes at a minimum:

```nix
{ config, pkgs, ... }:
{
  imports = [ ./hardware-configuration.nix ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "gradient";

  users.users.gradient = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    initialPassword = "changeme";
  };

  environment.systemPackages = with pkgs; [ git ];

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  system.stateVersion = "24.11"; # Use the version the installer generated
}
```

> **Important:** Set `system.stateVersion` to whatever the installer generated — don't change it.

Now install:

```bash
nixos-install
```

When prompted, set the root password. Then reboot:

```bash
reboot
```

Remove the USB drive when the machine restarts.

### 8. Log in and clone this config

Log in as `gradient` (password: `changeme` or whatever you set).

```bash
# Clone the config into your home directory
cd ~
git clone https://github.com/teddytennant/nixos-config.git temp-config

# Move everything into place
shopt -s dotglob
mv temp-config/* ~/
mv temp-config/.git ~/
mv temp-config/.gitignore ~/
rm -r temp-config
```

### 9. Replace the hardware configuration

The `hardware-configuration.nix` in this repo is specific to the original machine. Generate one for your hardware:

```bash
sudo nixos-generate-config --show-hardware-config > ~/hardware-configuration.nix
```

> This file is `.gitignore`-d so it won't overwrite the repo version when you commit.

### 10. Build and switch to the full config

```bash
sudo nixos-rebuild switch --flake /home/gradient#gradient
```

This will download and build everything — Hyprland, Neovim, Fish, all system packages and services. It takes a while on the first run.

> **If flakes aren't enabled yet** (you'll get an error about "experimental feature"), run this first:
> ```bash
> export NIX_CONFIG="experimental-features = nix-command flakes"
> ```
> Then re-run the `nixos-rebuild` command above.

### 11. Reboot

```bash
sudo reboot
```

### 12. Post-install setup

After rebooting, log in and take care of these one-time setup steps:

```bash
# Change your password from the temporary one
passwd

# Authenticate GitHub CLI
gh auth login

# Connect to Tailscale
sudo tailscale up

# Open Neovim (plugins are pre-installed via Nix, nothing to wait for)
nvim

# Inside Neovim, authenticate Copilot
# Run the Ex command:   :Copilot auth
```

Syncthing, Ollama, and OpenRGB services start automatically — no action needed.

---

## Rebuilding After Changes

After editing any `.nix` file:

```bash
sudo nixos-rebuild switch --flake /home/gradient#gradient
```
