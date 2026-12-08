# Me, on any machine. Terminal stuff only; the gui half is desktop.nix on
# linux and darwin.nix on the mac.
{ config, pkgs, lib, inputs, osConfig, ... }:

let
  inherit (pkgs.stdenv.hostPlatform) isLinux;

  # Link dotfiles straight to the checkout instead of the store, so editing
  # hyprland.lua or the nvim config is live without a rebuild. Nix still owns
  # *where* they go.
  repo = "${config.home.homeDirectory}/nixos";
  link = path: config.lib.file.mkOutOfStoreSymlink "${repo}/${path}";
in
{
  imports = [ inputs.rex.homeManagerModules.default ];

  home.stateVersion = "26.05";

  home.packages = with pkgs; [
    ripgrep fd jq yq-go fzf eza bat tree dust
    btop htop tmux yazi
    gh git-lfs
    unzip p7zip zip
    mtr iperf3 dnsutils nmap socat
    yt-dlp ffmpeg imagemagick
    nodejs python3 rustup gnumake
    nixd nixfmt
    fortune
  ]
  # the mac's cc is xcode's clang; a nix gcc in front of it breaks builds
  ++ lib.optionals isLinux [ gcc ];

  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
  };
  home.sessionPath = [ "$HOME/.local/bin" "$HOME/.cargo/bin" ];

  programs.bash = {
    enable = true;
    historySize = 100000;
    historyFileSize = 100000;
    historyControl = [ "ignoreboth" "erasedups" ];
    shellOptions = [ "histappend" "checkwinsize" "globstar" ];

    shellAliases = {
      ls = "ls --color=auto";
      ll = "ls -alF";
      la = "ls -A";
      sl = "ls";
      dc = "cd";
      y = "yazi";
      g = "git";
      rb = "nh os switch";
    };

    # ble.sh has to be sourced first and attached last
    bashrcExtra = ''
      [[ $- == *i* ]] && source ${pkgs.blesh}/share/blesh/ble.sh --attach=none
    '';

    initExtra = ''
      PS1='\u@\h:\[\e[38;5;83m\]\w\[\e[0m\]\$ '
      export LS_COLORS='rs=0:di=38;5;171:ln=36:or=40;31;01:ex=38;5;203:'

      if [[ ''${BLE_VERSION-} ]]; then
        bleopt default_keymap=vi
        bleopt complete_auto_complete=1
        bleopt complete_auto_history=1
        bleopt complete_auto_delay=1
        bleopt highlight_syntax= highlight_filename= highlight_variable=
        ble/util/import/eval-after-load lib/core-complete '
          ble-bind -m auto_complete -f TAB auto_complete/insert-on-end
        '
      fi

      # a quote from the void, cached so the prompt never waits on it.
      # `touch ~/.config/nofortune` to shut it up.
      if [[ ! -f ~/.config/nofortune ]]; then
        db=${../dotfiles/fortune}/void
        [[ -s ~/.cache/fortune ]] || fortune "$db" > ~/.cache/fortune 2>/dev/null
        printf '\e[97m%s\e[0m\n' "$(< ~/.cache/fortune)"
        (fortune "$db" > ~/.cache/fortune 2>/dev/null &)
        unset db
      fi

      [[ ''${BLE_VERSION-} ]] && ble-attach
    '';
  };

  programs.zoxide.enable = true;
  programs.fzf.enable = true;
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  programs.git = {
    enable = true;
    settings = {
      user.name = "Teddy Tennant";
      # email lives in ~/.config/git/local so it isn't in a public repo
      include.path = "~/.config/git/local";
      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
      rerere.enabled = true;
      diff.algorithm = "histogram";
      merge.conflictStyle = "zdiff3";
      fetch.prune = true;
      credential."https://github.com".helper = "!${pkgs.gh}/bin/gh auth git-credential";
    };
  };

  programs.neovim = {
    enable = true;
    viAlias = true;
    vimAlias = true;
    # lazyvim does the plugins; nix does the binaries it would otherwise
    # try to download through mason
    extraPackages = with pkgs; [
      lua-language-server stylua
      pyright ruff
      nixd
      tree-sitter
    ];
  };
  # TODO: the mac's nvim (molten notebooks, ~/.config/nvim) hasn't been merged
  # into dotfiles/nvim yet, so it's linux-only until it is.
  xdg.configFile."nvim" = lib.mkIf isLinux { source = link "dotfiles/nvim"; };
  # init.lua is ours (lazyvim), not the provider toggles home-manager writes
  xdg.configFile."nvim/init.lua".enable = lib.mkForce false;
  xdg.configFile."tmux/tmux.conf".source = link "dotfiles/tmux.conf";

  # Rex server, always up (lingering is on in base.nix, so it outlives
  # logout). It runs its own tailscale node, rex-<host>, which is how the mac,
  # the phone and the other laptop reach it. First start prints a sign-in link:
  # `rex server status`.
  #
  # A switch never restarts it (that would kill every session). Pick up a new
  # version with `systemctl --user restart rex` when you're ready.
  # On the mac the Rex app runs the server itself.
  services.rex = lib.mkIf isLinux {
    enable = true;
    tailscale.enable = true;
    tailscale.hostname = "rex-${osConfig.networking.hostName}";
  };
  xdg.configFile."rex/init.lua".source = link "dotfiles/rex/init.lua";

  # home-manager owns ~/.ssh/config so rex can drop its terminfo guard in
  # (otherwise ssh from a rex pane sends TERM=xterm-rex to boxes that don't
  # know it).
  # linux only: on the mac ~/.ssh/config is still hand-written.
  programs.ssh = lib.mkIf isLinux {
    enable = true;
    enableDefaultConfig = false;
  };
}
