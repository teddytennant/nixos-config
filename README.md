# nixos

My machines. Hyprland in geohot's boring theme (black, no gaps, no
animations), ghostty, bash, nvim. Small on purpose: if a file isn't pulling
its weight it goes.

```
flake.nix            inputs, the machine list
lib/mksystem.nix     machine name -> nixosSystem
machines/p14s        thinkpad: power, battery, tpm unlock, fingerprint
machines/m1          macbook pro 16" (m1 pro) on asahi
machines/mbp         the same laptop's macOS side: brew apps and formulae
modules/nixos.nix    every linux machine: nix, users, memory, network privacy
modules/darwin.nix   every mac: macOS defaults, keyboard, homebrew, touch id
modules/desktop.nix  hyprland, greetd, keyd, audio, fonts
modules/ai.nix       llama.cpp, agents
home/                home-manager: cli in default.nix (everywhere), gui in
                     desktop.nix (linux), mac bits in darwin.nix
pkgs/                things nixpkgs doesn't have (rex-gpui)
dotfiles/            real config files, linked out of the checkout
bin/                 linux scripts, end up in ~/.local/bin
```

Dotfiles are symlinked to the checkout, not the store, so edits to
`hyprland.lua` or the nvim config are live. Nix decides where things go; the
files themselves stay plain files you can read on github.

## Install

```sh
git clone https://github.com/teddytennant/nixos-config ~/nixos
cd ~/nixos
sudo nixos-generate-config --show-hardware-config > machines/$HOST/hardware.nix   # new disk only
sudo nixos-rebuild switch --flake .#$HOST    # p14s or m1
```

After that it's `make switch` (or `rb` from anywhere).

Things that aren't in the repo on purpose:

- git email: `~/.config/git/local`
- models: `~/models/*.gguf`
- one-off hyprland bits: `~/.config/hypr/local.lua` (monitor scale per machine is
  `hypr/host.lua`, written by nix)

## Rex

The server comes from superlogical's own flake (preview channel) and runs as
a user service with its own tailscale node, `rex-<host>`. First start wants a
sign-in: `rex server status` prints the link. `make up` pulls new previews;
`systemctl --user restart rex` actually switches to one (that ends sessions,
so it's on you).

Rex has no linux gui yet, so the client is
[rex-gpui](https://github.com/Adityabhaskar685/rex-gpui): Zed's gpui and
libghostty-vt, sessions in a title-bar menu like the mac app, no sidebar.
`Super+R` opens it. It's packaged in `pkgs/` against libghostty-vt 1.4.0;
ghostty main has moved its C API on and rex-gpui doesn't build against that
yet, so bumping either one means checking the other.

## Privacy

Nothing listens except over tailscale. DNS is DoT to quad9 with dot.sb as
fallback, never the network's resolver. Random MAC per SSID, no hostname in
DHCP, rotating v6 addresses. sudo is sudo-rs and asks for a password (or a
finger).

Agents run in `jail`: `jail claude` gets the current repo, the network and its
own config dir. Not `~/.ssh`, not the browser profile, not the gh token, not
the other repos. Local models go through `llm`, which serves on 127.0.0.1.

## macOS

Same repo, `darwinConfigurations.mbp`. Nix does the cli (everything in
`home/default.nix`) and the settings; brew does mac apps and what nixpkgs
doesn't have, declared in `machines/mbp`. Fish here, bash on linux.

```sh
# nix, from determinate (owns the daemon; nix-darwin is told hands off)
curl -fsSL https://install.determinate.systems/nix | sh -s -- install
git clone https://github.com/teddytennant/nixos-config ~/nixos
cd ~/nixos
sudo nix run nix-darwin -- switch --flake .#mbp    # first time only
```

After that `make switch` (or `rb`). Existing files home-manager takes over
(fish config, rex init.lua) are moved aside as `*.bak`. Brew cleanup is
`"none"`, so nothing unlisted gets uninstalled; flip it to `"zap"` in
`modules/darwin.nix` when the lists are complete.

Not managed on the mac yet: nvim (its config, with molten notebooks, still
needs merging into `dotfiles/nvim`) and `~/.ssh/config`.

## Asahi

Asahi first (from macOS: `curl https://alx.sh | sh`, pick UEFI-only, give it
150GB), then boot the nixos-apple-silicon installer, `mkfs.btrfs -L nixos`
the free space, mount it with `-o compress=zstd` and the asahi ESP at `/mnt`
and `/mnt/boot`, and:

```sh
nixos-generate-config --root /mnt --show-hardware-config > machines/m1/hardware.nix
nixos-install --flake .#m1
```

The asahi kernel isn't in a binary cache, so the first build compiles it.
Wifi wants iwd (already set). Need more room later? Shrink macOS from macOS,
make a partition in the gap, `btrfs device add` it to `/`. Going the other way
(giving space back to macOS) means reinstalling, so err small. To refresh wifi/camera firmware, rerun the asahi
installer from macOS and pick "rebuild vendor firmware".
