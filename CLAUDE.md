# Project Notes

## System

- Passwordless sudo is configured - run commands directly without prompting
- NixOS flake-based config. Rebuild with: `sudo nixos-rebuild switch --flake /home/gradient#gradient`

## Git

- Never add Co-Authored-By lines for Claude
- Author/committer: Teddy Tennant <teddytennant@icloud.com>

## Shell Configuration

Fish shell config: `~/.config/fish/config.fish`

## Workflow

- After completing a task on the project, run the tests if applicable
- After tests pass, commit and push to GitHub
