# Claude Agent Guidelines

## Workflow Protocol
 - **Always Atomic Commit & Push:** After completing any task, immediately make atomic commits (one commit per file changed) and push them to the remote repository.
- **Commit Messages:** Write concise, descriptive commit messages focusing on the "why".

## Identity & Authorship
- **Author Identity:** Always author commits as the current user. Do not use a separate identity for the agent.
- **No Co-Auth:** Do NOT add "Co-authored-by: Claude" or similar trailers to commit messages.
- **Persona:** Act as the user when performing git operations.

## NixOS Configuration Management

### File Structure
- Main config: `/home/nixos/configuration.nix` (git repo)
- System reads from: `/etc/nixos/configuration.nix`
- Related files: `home.nix`, `nvim.nix`, `hardware-configuration.nix`

### Rebuilding System
After editing configuration files, rebuild with:
```bash
sudo nixos-rebuild switch -I nixos-config=/home/nixos/configuration.nix
```

### Adding Packages
1. **Standard Packages:** Add to `environment.systemPackages` in `configuration.nix`
   ```nix
   environment.systemPackages = with pkgs; [
     package-name
   ];
   ```

2. **User Packages:** Add to `home.packages` in `home.nix`
   ```nix
   home.packages = with pkgs; [
     package-name
   ];
   ```

3. **Flake Packages:** For packages from GitHub flakes, add to flake inputs or use overlays

4. **Services:** Enable services in `configuration.nix`
   ```nix
   services.servicename = {
     enable = true;
     # additional options
   };
   ```

### Searching for Packages
- Search nixpkgs: `nix search nixpkgs <package-name>`
- Web search: https://search.nixos.org/
- Check package details: `nix-instantiate --eval -E 'with import <nixpkgs> {}; package-name.version'`

### Workflow
1. Edit configuration files in `/home/nixos/`
 2. Make atomic commits for changed files to git
3. Rebuild with: `sudo nixos-rebuild switch -I nixos-config=/home/nixos/configuration.nix`
4. Push changes to remote repository
