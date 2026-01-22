# nixos-config

My NixOS system configuration with declarative package management and application setup.

## Overview

This repository contains a complete NixOS system configuration that manages:
- System packages and tools
- Neovim with LazyVim framework
- Fish shell configuration
- Terminal and application settings
- Development tools and language servers

## Structure

- `configuration.nix` - Main NixOS system configuration
- `nvim.nix` - Neovim setup with LazyVim and plugins
- `hardware-configuration.nix` - Auto-generated hardware configuration
- `.config/` - User-level configuration files for various applications

## Features

### Neovim
- LazyVim framework for modern Lua-based configuration
- Language servers (LSP) via Mason
- Treesitter for syntax highlighting and code analysis
- Telescope for fuzzy finding
- GitHub Copilot integration
- Multiple theme options (Tokyo Night, Catppuccin)
- Smart completion with blink.cmp and nvim-cmp
- Window transparency at 0.95 opacity

### System Tools
- Git and GitHub CLI
- Claude Code for AI-assisted development
- Node.js, Rust, and Python development environments
- Zoxide for directory navigation
- Superfile for file management
- Ripgrep and fd for fast searching

### Services
- OpenSSH for remote access
- Tailscale for secure networking
- NetworkManager for network connections

## Building

To apply this configuration:

```bash
sudo nixos-rebuild switch -I nixos-config=/home/nixos/nixos-config/configuration.nix
```

## Development

The Neovim configuration uses Nix to manage all plugins, ensuring reproducible and declarative setups. Lazy.nvim is configured to use only Nix-managed plugins with update checks disabled to prevent conflicts.

All Treesitter parsers are managed by Nix rather than auto-installed to maintain consistency with the declarative approach.