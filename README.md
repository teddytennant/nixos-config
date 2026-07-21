# nixos-config

Personal NixOS configuration (flakes + home-manager). Hyprland/Sway desktop, declarative tooling, theme switching, and a pile of custom packages.

This is a working machine config, not a distro installer. Steal pieces; don't expect a one-shot clone-and-boot.

## Layout

```
flake.nix                 # Inputs + nixosConfigurations.nixos
configuration.nix         # System: boot, networking, services, packages
hardware-configuration.nix # Machine-specific (regenerate on your hardware)
home.nix                  # home-manager: user packages, git, shells, services
hyprland.nix / waybar.nix # Desktop pieces pulled in from configuration.nix
nvim.nix                  # Neovim + LazyVim plugins via Nix
scripts/                  # Desktop helpers (theme-switch, wallpaper, power, …)
.config/                  # Tracked dotfiles (fish, sway, nvim lua, …)
```

Host and user are both named `nixos`. Paths under `/home/nixos` are hard-coded in a few places - change those if you adopt this under another name.

## Highlights

- **Desktop** - Hyprland + Sway configs, Waybar, fuzzel, themed lock screens
- **theme-switch** - one command to retheme terminal, editors, browsers, bar, lock
- **Neovim** - LazyVim, Mason off, LSP/treesitter from Nix
- **Shells** - Fish + Bash (ble.sh), Starship on fish, zoxide as `cd`
- **Local AI** - Ollama, llama.cpp wrappers, whisper-overlay STT
- **Networking** - NetworkManager + iwd, Tailscale, Syncthing, firewall on
- **Audio** - PipeWire low-latency, OpenRGB, LibrePods
- **VMs** - libvirt on demand (`omarchy` / `windows` fish helpers)

## Using this config

1. Install NixOS however you like and enable flakes.
2. Clone somewhere durable (this tree is also the home directory on the original machine):

   ```bash
   git clone https://github.com/teddytennant/nixos-config.git
   cd nixos-config
   ```

3. Regenerate hardware config for *your* machine (don't use the checked-in UUIDs):

   ```bash
   sudo nixos-generate-config --show-hardware-config > hardware-configuration.nix
   ```

4. Edit identity bits before building:
   - `flake.nix` - configuration name
   - `configuration.nix` - `networking.hostName`, `users.users.*`
   - `home.nix` - `home.username`, `home.homeDirectory`, and set `programs.git` user name/email
   - any hard-coded `/home/nixos/...` paths you care about

5. Build:

   ```bash
   sudo nixos-rebuild switch --flake .#nixos
   # or, once nh is available:
   nh os switch
   ```

## Rebuild after edits

```bash
sudo nixos-rebuild switch --flake /home/nixos#nixos
# or
nh os switch
```

## Notes

- `hardware-configuration.nix` is machine-specific (disk UUIDs, LUKS). Treat it as a sample.
- Secrets stay out of this repo (API keys, wifi 802.1X creds, SSH keys). `scripts/eduroam-setup` prompts interactively and writes to `/var/lib/iwd`.
- Git `user.name` / `user.email` are not set in this config; configure them locally or in `home.nix`.
- Passwordless sudo for `wheel` is intentional on this machine - tighten if that isn't what you want.

## License

[MIT](LICENSE) - use, copy, and modify freely.
