{ config, lib, pkgs, inputs, ... }:

{
  imports = [
    ./hyprland.nix
    ./waybar.nix
    inputs.whisper-overlay.homeManagerModules.default
  ];

  # Push-to-talk speech-to-text. Hotkey is KEY_F23 (laptop Copilot key, and
  # Apex Pro right Win remapped to F23 via keyd in configuration.nix).
  # autoStart = true so the model is loaded into RAM at login. The realtime
  # tiny.en model actually burns ~1.5 W continuously when idle (it's not a
  # pure epoll wait — there's background VAD/warmup), so stt-autopause
  # below SIGSTOPs the worker until whisper-overlay opens a TCP connection
  # on F23 press. Model stays resident → resume is instant.
  # CPU-only (Radeon 860M has no CUDA); small.en/tiny.en keep it usable.
  services.realtime-stt-server = {
    enable = true;
    autoStart = true;
    model = "small.en";
    modelRealtime = "tiny.en";
    language = "en";
  };
  # Pin torch.hub cache to the service's StateDirectory so the silero-vad
  # download + trusted_list survive across nuking ~/.cache. Without this,
  # torch reads $XDG_CACHE_HOME/torch/hub (i.e. ~/.cache/torch/hub).
  systemd.user.services.realtime-stt-server.Service.Environment = [
    "TORCH_HOME=%S/realtime-stt-server/.cache/torch"
  ];

  # Auto-pause the STT worker when whisper-overlay isn't actively
  # connected. See scripts/stt-autopause for the polling logic.
  systemd.user.services.stt-autopause = {
    Unit = {
      Description = "Auto-pause realtime-stt-server when whisper-overlay is idle";
      After = [ "realtime-stt-server.service" ];
      Wants = [ "realtime-stt-server.service" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "/home/nixos/scripts/stt-autopause";
      Restart = "on-failure";
      RestartSec = 2;
      # Need procps (pkill/pgrep) + coreutils on PATH. Use the stable
      # system-wide symlinks rather than pinning specific store paths.
      Environment = [ "PATH=/run/current-system/sw/bin:/run/wrappers/bin" ];
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
  home.username = "nixos";
  home.homeDirectory = "/home/nixos";

  home.pointerCursor = {
    name = "macOS";
    package = pkgs.apple-cursor;
    size = 24;
    gtk.enable = true;
  };

  # GTK dark mode
  gtk = {
    enable = true;
    theme = {
      name = "Adwaita-dark";
      package = pkgs.gnome-themes-extra;
    };
  };

  # theme-switch owns ~/.config/gtk-4.0/gtk.css (writes a real per-palette file);
  # gtk.theme makes HM also generate it, which collides on every rebuild. Keep
  # gtk.theme for settings.ini (gtk-theme-name/cursor) but stop HM owning gtk.css.
  xdg.configFile."gtk-4.0/gtk.css".enable = lib.mkForce false;

  dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
    };
    "org/gnome/nautilus/preferences" = {
      show-delete-permanently = true;
    };
  };

  # QT dark mode (follow GTK theme)
  qt = {
    enable = true;
    platformTheme.name = "gtk";
  };

  # Link the configuration file in current directory to the specified location in home directory
  # home.file.".config/i3/wallpaper.jpg".source = ./wallpaper.jpg;

  # Link all files in `./scripts` to `~/.config/i3/scripts`
  # home.file.".config/i3/scripts" = {
  #   source = ./scripts;
  #   recursive = true;   # link recursively
  #   executable = true;  # make all files executable
  # };

  # encode the file content in nix configuration file directly
  # home.file.".xxx".text = ''
  #     xxx
  # '';

  # set cursor size and dpi for 4k monitor
  # xresources.properties = {
  #   "Xcursor.size" = 16;
  #   "Xft.dpi" = 172;
  # };

  # Packages that should be installed to the user profile.
  home.packages = with pkgs; [
    # here is some command line tools I use frequently
    # neofetch
    # nnnt # terminal file manager
    blesh    # Bash Line Editor: fish-style autosuggestions + syntax highlighting + vi keymap for bash
    nautilus # file manager
    nwg-displays # GUI display layout for wlroots; writes ~/.config/hypr/monitors.conf
    wlr-randr    # nwg-displays runtime dependency (output query/apply)
    mako     # wayland notifications (config owned by theme-switch)
    whisper-overlay # push-to-talk STT (overlay client; hotkey KEY_F23)

    # The hyprland HM module installs xdg-desktop-portal-hyprland into the
    # user profile, which causes xdp 1.20 to *only* scan the user-profile
    # portals dir for .portal files (system-level extraPortals get shadowed).
    # Drop the matching backends here so their .portal manifests land in the
    # same dir and get picked up.
    xdg-desktop-portal-gtk
    xdg-desktop-portal-termfilechooser

    # archives
    zip
    xz
    unzip
    p7zip
    file-roller # GUI archive manager — integrates with Nautilus, prompts for password on encrypted 7z

    # utils
    ripgrep # recursively searches directories for a regex pattern
    jq # A lightweight and flexible command-line JSON processor
    yq-go # yaml processor https://github.com/mikefarah/yq
    eza # A modern replacement for ‘ls’
    fzf # A command-line fuzzy finder

    # networking tools
    mtr # A network diagnostic tool
    iperf3
    ookla-speedtest # official Ookla `speedtest` CLI
    dnsutils  # `dig` + `nslookup`
    ldns # replacement of `dig`, it provide the command `drill`
    aria2 # A lightweight multi-protocol & multi-source command-line download utility
    yt-dlp # video downloader (YouTube, VK, etc.)
    socat # replacement of openbsd-netcat
    nmap # A utility for network discovery and security auditing
    ipcalc  # it is a calculator for the IPv4/v6 addresses

    # misc
    # file
    # which
    # tree
    # gnused
    # gnutar
    # gawk
    # zstd
    # gnupg

    # nix related
    #
    # it provides the command `nom` works just like `nix`
    # with more details log output
    nix-output-monitor

    # productivity
    vscodium # VS Code without Microsoft telemetry/branding
    hugo # static site generator
    glow # markdown previewer in terminal
    openclaude # multi-provider Claude Code-style coding agent (OpenAI, Gemini, Ollama, etc.)
    # authenticator app — undecided, see conversation
    tt # terminal typing test

    kitty # secondary terminal (ghostty stays default)
    alacritty # secondary terminal
    # ghostty is the default ($mod+Return, TERMCMD, $TERMINAL); pkg + GL wrap
    # live in configuration.nix

    btop  # replacement of htop/nmon
    htop
    tmux
    iotop # io monitoring
    iftop # network monitoring

    # system call monitoring
    strace # system call monitoring
    ltrace # library call monitoring
    lsof # list open files

    # system tools
    sysstat
    lm_sensors # for `sensors` command
    ethtool
    pciutils # lspci
    usbutils # lsusb
    libimobiledevice # ideviceinfo / idevice_id — pair and inspect iOS devices for xtool
    ifuse            # fuse-mount iOS device storage

    # desktop / Wayland
    swayimg
    playerctl
    swayosd
    wtype
    wl-clipboard
    wl-clip-persist
    grim
    slurp
    awww # wayland wallpaper daemon (formerly swww)
    mpvpaper
    linux-wallpaperengine # open-source Wallpaper Engine renderer (needs WE assets/ from Steam)
    ffmpegthumbnailer
    libnotify
    rofi
    papirus-icon-theme
    (pkgs.symlinkJoin {
      name = "quickshell-with-qtmultimedia";
      paths = [ pkgs.quickshell ];
      buildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/quickshell \
          --prefix QML2_IMPORT_PATH : ${pkgs.qt6.qtmultimedia}/${pkgs.qt6.qtbase.qtQmlPrefix} \
          --prefix QT_PLUGIN_PATH : ${pkgs.qt6.qtmultimedia}/${pkgs.qt6.qtbase.qtPluginPrefix}
      '';
    })
    inotify-tools   # watchers used by quickshell bar scripts
    (pkgs.symlinkJoin {
      name = "brave-silent-debug";
      # enableVideoAcceleration injects AcceleratedVideoDecodeLinuxGL/Encoder,
      # which VPE-hangs the Radeon 860M (same fix as brave-origin.nix)
      paths = [ (pkgs.brave.override { enableVideoAcceleration = false; }) ];
      buildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/brave --add-flags "--silent-debugger-extension-api --password-store=basic --load-extension=/home/nixos/.config/BraveSoftware/themes"
      '';
    })
    (pkgs.symlinkJoin {
      name = "brave-origin-themed";
      paths = [ (pkgs.callPackage ./brave-origin.nix {}) ];
      buildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/brave-origin --add-flags "--silent-debugger-extension-api --password-store=basic --load-extension=/home/nixos/.config/BraveSoftware/themes"
      '';
    })

    # knowledge management
    obsidian
    zed-editor

    # messaging
    hyprlock
    cliphist
    signal-desktop
    discord
    # telegram-desktop: installed manually from upstream (~/.local/opt/Telegram,
    # run via the ~/.local/bin/telegram-desktop steam-run wrapper) because
    # nixpkgs lags the release. Self-updates via Telegram's own Updater.
    signal-cli
    nchat # terminal-based Telegram (and WhatsApp) client
    bluetui
    impala
    pavucontrol
    vlc

    # gaming / emulation
    ryubing  # Switch emulator (community-maintained Ryujinx fork; upstream Ryujinx was DMCA'd)

    # DAW / audio production
    reaper
    sfizz-ui
    dragonfly-reverb
    qpwgraph
    carla
    decent-sampler
    lsp-plugins
    # Live patch-switching host for the malletSTATION (not in nixpkgs).
    # Hosts SFZ via Carla/LinuxSampler and SF2 via Fluidsynth; both backends
    # must be on PATH/available for its engines to come up.
    (pkgs.callPackage ./konfyt.nix {})
    linuxsampler
    fluidsynth
    # Patch scli: urwid 3.x uses EpollSelector by default, which fails with
    # EPERM on certain fds. Force PollSelector instead (urwid#1025).
    (scli.overrideAttrs (old: {
      postPatch = (old.postPatch or "") + ''
        sed -i '1a import selectors; selectors.DefaultSelector = selectors.PollSelector' scli
      '';
    }))
    qrencode
  ];


  # Listen for logind lock signal (e.g. short power button tap) and run hyprlock.
  services.hypridle = {
    enable = true;
    settings = {
      general = {
        lock_cmd = "pidof hyprlock || hyprlock";
        before_sleep_cmd = "loginctl lock-session";
        after_sleep_cmd = "hyprctl dispatch dpms on";
      };
    };
  };

  # mako (Wayland notifications): installed via home.packages and started
  # from hyprland exec-once. Config at ~/.config/mako/config is owned by
  # theme-switch so palettes swap per theme — do NOT declare services.mako
  # here; home-manager would re-symlink a hardcoded config each rebuild.

  # Ghostty (primary terminal): config at ~/.config/ghostty/config is owned by
  # theme-switch so the palette + opacity swap per theme — do NOT declare
  # xdg.configFile."ghostty/config" here. Home-manager would re-symlink a
  # hardcoded (single-theme) config into the read-only store each rebuild, and
  # theme-switch's `cat >` through that symlink fails (EROFS), aborting the
  # whole switch under `set -e`. Same rule as mako above. The static bits
  # (keybinds, padding, gtk-custom-css = tabs.css) live in theme-switch's
  # ghostty heredoc; tabs.css itself is a standalone file in that dir.

  # Alacritty config is owned by theme-switch (like ghostty/kitty/mako), NOT
  # declared here: a home-manager store symlink is read-only, so theme-switch's
  # `cat >` would hit EROFS and abort the whole switch under `set -e`, and a
  # rebuild would revert the live palette to a single hardcoded theme.
  # See ~/bin/theme-switch (Alacritty block).

  # termfilechooser only reads its config from $XDG_CONFIG_HOME, never /etc/xdg.
  xdg.configFile."xdg-desktop-portal-termfilechooser/config".text = ''
    [filechooser]
    cmd=yazi-wrapper.sh
    default_dir=$HOME
    env=TERMCMD=ghostty --class=dev.local.Termfilechooser -e
    open_mode=suggested
    save_mode=suggested
  '';



  # LV2/VST3 plugin paths for REAPER
  home.sessionVariables = {
    TERMINAL = "alacritty"; # default terminal for apps that honor $TERMINAL
    LV2_PATH = "${pkgs.sfizz-ui}/lib/lv2:${pkgs.dragonfly-reverb}/lib/lv2";
    VST3_PATH = "${pkgs.sfizz-ui}/lib/vst3:${pkgs.dragonfly-reverb}/lib/vst3";
  };

  # REAPER extensions (ReaPack + SWS) → UserPlugins
  home.file.".config/REAPER/UserPlugins/reaper_reapack-x86_64.so".source =
    "${pkgs.reaper-reapack-extension}/UserPlugins/reaper_reapack-x86_64.so";
  home.file.".config/REAPER/UserPlugins/reaper_sws-x86_64.so".source =
    "${pkgs.reaper-sws-extension}/UserPlugins/reaper_sws-x86_64.so";

  # REAPER track template: Mallet SFZ (sfizz + Dragonfly Hall Reverb)
  home.file.".config/REAPER/TrackTemplates/MalletSFZ.RTrackTemplate".text = ''
    <TRACK {00000000-0000-0000-0000-000000000001}
      NAME "Mallet SFZ"
      PEAKCOL 16576
      BEAT -1
      AUTOMODE 0
      VOLPAN 1 0 -1 -1 1
      MUTESOLO 0 0 0
      IPHASE 0
      PLAYOFFS 0 1
      ISBUS 0 0
      BUSCOMP 0 0 0 0 0
      SHOWINMIX 1 0.6667 0.5 1 0.5 0 0 0
      SEL 0
      REC 1 5088 1 0 0 0 0 0
      VU 2
      TRACKHEIGHT 0 0 0 0 0 0
      INQ 0 0 0 0.5 100 0 0 100
      NCHAN 2
      FX 1
      TRACKID {00000000-0000-0000-0000-000000000001}
      PERF 0
      MIDIOUT -1
      MAINSEND 1 0
      <FXCHAIN
        WNDRECT 0 0 800 600
        SHOW 0
        LASTSEL 0
        DOCKED 0
        BYPASS 0 0 0
        <LV2 "sfizz" http://sfztools.github.io/sfizz 0
        >
        FLOATPOS 0 0 0 0
        FXID {00000000-0000-0000-0000-000000000002}
        WAK 0 0
        BYPASS 0 0 0
        <LV2 "Dragonfly Hall Reverb" urn:dragonfly:hall 0
        >
        FLOATPOS 0 0 0 0
        FXID {00000000-0000-0000-0000-000000000003}
        WAK 0 0
      >
    >
  '';

  # OBS Studio - screen recording & streaming
  programs.obs-studio = {
    enable = true;
  };

  # delta - syntax-highlighting pager for git
  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      navigate = true;
      side-by-side = true;
      line-numbers = true;
    };
  };

  # basic configuration of git (set user.name / user.email yourself)
  programs.git = {
    enable = true;
    settings = {
      credential = {
        "https://github.com".helper = "!/run/current-system/sw/bin/gh auth git-credential";
        "https://gist.github.com".helper = "!/run/current-system/sw/bin/gh auth git-credential";
      };
    };
  };

  # starship - an customizable prompt for many shells
  programs.starship = {
    enable = true;
    # bash uses the classic `user@host:path$` prompt instead (see initExtra),
    # so keep starship off bash. Fish still gets it.
    enableBashIntegration = false;
    # custom settings
    settings = {
      add_newline = false;
      aws.disabled = true;
      gcloud.disabled = true;
      line_break.disabled = true;
    };
  };

  # aerc - a terminal-based email client
  programs.aerc = {
    enable = true;
  };

  # zoxide - a smarter cd command that tracks your most used directories.
  # --cmd cd replaces `cd` itself: `cd <real dir>` still cds there, `cd -`
  # still goes to OLDPWD, but `cd wizard` from anywhere jumps to the most-used
  # match by frecency (e.g. .../wizard over .../wizard-ahe) instead of whatever
  # the history autosuggestion last saw.
  programs.zoxide = {
    enable = true;
    enableBashIntegration = true;
    enableFishIntegration = true;
    options = [ "--cmd cd" ];
  };

  # direnv — auto-load devShells per project
  programs.direnv = {
    enable = true;
    enableFishIntegration = false;
    nix-direnv.enable = true;
  };

  programs.bash = {
    enable = true;
    enableCompletion = true;

    # Runs at the TOP of ~/.bashrc, for every bash (login/interactive/scripts).
    # Mirrors the global `set -gx` env from config.fish so behaviour matches fish.
    bashrcExtra = ''
      export PATH="$PATH:$HOME/bin:$HOME/.local/bin:$HOME/.npm-global/bin:$HOME/.opencode/bin:$HOME/.cargo/bin:$HOME/.grok/bin:$HOME/.local/opt/swift/bin-wrapped:$HOME/go/bin"

      # Swift 6.3 shared libs (official Linux toolchain under ~/.local/opt/swift)
      if [ -f "$HOME/.local/opt/swift/libpath" ]; then
        export LD_LIBRARY_PATH="$(cat "$HOME/.local/opt/swift/libpath")''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
      fi

      export TERMINFO_DIRS=/run/current-system/sw/share/terminfo
      export PKG_CONFIG_PATH="/nix/store/dc72jfp5c14q51ji8xdkkvlpblilh15p-openssl-3.6.1-dev/lib/pkgconfig''${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
      export CLAUDE_CODE_NO_FLICKER=1
      export LIBVA_DRIVER_NAME=iHD

      # spore → xAI (token helper auto-refreshes from local OAuth state)
      export SPORE_PROVIDER=openai
      export SPORE_BASE_URL=https://api.x.ai/v1/chat/completions
      export SPORE_MODEL=grok-4.5
      export SPORE_API_KEY_CMD="$HOME/.local/bin/xai-oauth-token"

      # ble.sh — load here but defer the actual attach to the first prompt
      # (--attach=prompt). home-manager emits direnv/starship/zoxide AFTER our
      # initExtra, so attaching at first-prompt is what lets ble.sh wrap their
      # fully-configured PROMPT_COMMAND instead of racing it.
      if [[ $- == *i* ]] && [[ -f ${pkgs.blesh}/share/blesh/ble.sh ]]; then
        source ${pkgs.blesh}/share/blesh/ble.sh --attach=prompt
      fi
    '';

    # Runs at the BOTTOM of ~/.bashrc (interactive only, after starship/zoxide).
    # This is where the fish feel lives: autosuggestions, vi keys, Tab-to-accept.
    initExtra = ''
      if [[ ''${BLE_VERSION-} ]]; then
        # fish-style vi editing + inline gray autosuggestions from history
        bleopt default_keymap=vi
        bleopt complete_auto_complete=1   # show the gray suggestion as you type
        bleopt complete_auto_history=1    # draw suggestions from command history
        bleopt complete_auto_delay=1      # near-instant (ms), like fish

        # No syntax highlighting — plain input text, only the gray autosuggestion.
        # (Turns off the "little red thing" ble.sh puts on unknown commands.)
        bleopt highlight_syntax=
        bleopt highlight_filename=
        bleopt highlight_variable=

        # Accept the gray autosuggestion with Tab (right-arrow, C-f and End
        # already do by default). While a suggestion is showing, ble.sh pushes
        # a dedicated "auto_complete" keymap on top of vi_imap — so the accept
        # keys must be bound THERE, not in vi_imap. Tab is the C-i byte. When no
        # suggestion is showing this keymap is inactive, so Tab still runs normal
        # completion. Deferred until lib/core-complete (which defines the keymap
        # and the widget) loads.
        ble/util/import/eval-after-load lib/core-complete '
          ble-bind -m auto_complete -f C-i auto_complete/insert-on-end
          ble-bind -m auto_complete -f TAB auto_complete/insert-on-end
        '
      fi

      # ---- classic bash look (geohot-style): user@host:path$ + colored ls ----
      # Prompt: white user@host, soft green cwd (256-color 83). ble.sh renders it.
      PS1='\u@\h:\[\e[38;5;83m\]\w\[\e[0m\]\$ '

      # Minimal ls palette: directories light violet (171), executables salmon
      # (203), symlinks cyan; regular files stay the terminal's default (white).
      # Pastel 256-color shades (green/red were maxed, so lighter = toward white).
      export LS_COLORS='rs=0:di=38;5;171:ln=36:or=40;31;01:ex=38;5;203:'
      alias ls='ls --color=auto'
      alias ll='ls -alF --color=auto'
      alias la='ls -A --color=auto'
      alias grep='grep --color=auto'

      # ---- interactive functions ported from config.fish ----
      spf() {
        command superfile "$@"
        local lastdir="$HOME/.local/state/superfile/lastdir"
        if [[ -f $lastdir ]]; then
          source "$lastdir"
          rm -f "$lastdir"
        fi
      }

      c() {
        claude --dangerously-skip-permissions "$@"
        printf '\e[?1049l\e[H\e[2J'
      }

      ocx-p() { "$HOME/.local/bin/openclaude-xai" -p "$@"; }

      dl() {
        if ! curl -s -o /dev/null http://127.0.0.1:8089/v1/models; then
          echo "starting llama-server..."
          nohup llama-server -m ~/models/deckard-gemma4-q4.gguf \
            --host 127.0.0.1 --port 8089 \
            -ngl 99 -c 16384 --jinja --api-key sk-local \
            >/tmp/llama-server.log 2>&1 &
          while ! curl -s -o /dev/null http://127.0.0.1:8089/v1/models; do
            sleep 0.5
          done
        fi
        droid "$@"
      }

      nosleep() {
        if pgrep -f "systemd-inhibit --who=nosleep" >/dev/null; then
          echo "nosleep already active"; return 0
        fi
        setsid systemd-inhibit \
          --who=nosleep \
          --why="user opted out of lid-close suspend" \
          --what=handle-lid-switch \
          --mode=block \
          sleep infinity </dev/null >/dev/null 2>&1 &
        disown
        echo "lid close will not suspend (run 'nosleep-off' to revert)"
      }

      nosleep-off() {
        local pid
        pid=$(pgrep -of "systemd-inhibit --who=nosleep")
        if [[ -z $pid ]]; then
          echo "nosleep was not active"; return 0
        fi
        pkill -g "$pid"
        echo "lid close will suspend again"
      }

      # kitten ssh inside kitty (remote gets kitty terminfo), plain ssh elsewhere
      ssh() {
        if [[ $TERM == xterm-kitty ]] && command -v kitten >/dev/null; then
          kitten ssh "$@"
        else
          command ssh "$@"
        fi
      }

      # fish_greeting equivalent: a cached fortune, refreshed in the background
      if command -v fortune >/dev/null; then
        __greet_cache="$HOME/.cache/fortune-cache"
        [[ -s $__greet_cache ]] || fortune ~/.local/share/fortune/void >"$__greet_cache" 2>/dev/null
        printf '\e[97m'; cat "$__greet_cache" 2>/dev/null; printf '\e[0m\n'
        (fortune ~/.local/share/fortune/void >"$__greet_cache" 2>/dev/null &)
        unset __greet_cache
      fi
    '';

    # set some aliases, feel free to add more or remove some
    shellAliases = {
      k = "kubectl";
      urldecode = "python3 -c 'import sys, urllib.parse as ul; print(ul.unquote_plus(sys.stdin.read()))'";
      urlencode = "python3 -c 'import sys, urllib.parse as ul; print(ul.quote_plus(sys.stdin.read()))'";

      # zoxide's --cmd cd renames z/zi to cd/cdi; keep the familiar names too.
      z = "cd";
      zi = "cdi";

      # ---- ported from config.fish ----
      w = "wizard";
      claudel = "ANTHROPIC_AUTH_TOKEN=ollama ANTHROPIC_BASE_URL=http://localhost:11434 claude --model glm-4.7-flash:latest --dangerously-skip-permissions";
      rgboff = "openrgb --mode off";
      rgbred = "openrgb --mode static --color FF0000";
      rgbblue = "openrgb --mode static --color 0000FF";
      rgbgreen = "openrgb --mode static --color 00FF00";
      rgbwhite = "openrgb --mode static --color FFFFFF";
      rgbpurple = "openrgb --mode static --color 800080";
      rgbyellow = "openrgb --mode static --color FFD700";
      rgborange = "openrgb --mode static --color FF4500";
      rgbcyan = "openrgb --mode static --color 00FFFF";
      rgbpink = "openrgb --mode static --color FF1493";
      qwen16 = "ollama run qwen3.5:9b-bf16";
      dk = "llama-cli -m ~/models/deckard-gemma4.gguf --jinja -ngl 99 -c 8192 -cnv";
      kd = "llama-cli -m ~/models/deckard-gemma4-q4.gguf --jinja -ngl 99 -c 8192 -cnv";
      hc = "llama-cli -m ~/models/qwen36-27b-iq3xs.gguf --jinja -ngl 99 -fa on -c 4096 -cnv";
      openwebui = "$HOME/scripts/openwebui-launch";
      openwebui-stop = "$HOME/scripts/openwebui-stop";
      emptytrash = "trash-empty -f";
      update = "nh os switch -u";
      eduroam = "$HOME/scripts/eduroam-setup";
      wifi-join = "$HOME/scripts/eduroam-setup";
      ocx = "$HOME/.local/bin/openclaude-xai";
      openclaude-xai = "$HOME/.local/bin/openclaude-xai";
    };
  };
 
  # Persist Wayland clipboard after source app closes / loses ownership.
  # Fixes XWayland apps (e.g. grok CLI using arboard) where Ctrl+V finds nothing
  # because the X11 selection never reaches the Wayland clipboard durably.
  systemd.user.services.wl-clip-persist = {
    Unit = {
      Description = "Persist Wayland clipboard contents";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${pkgs.wl-clip-persist}/bin/wl-clip-persist --clipboard regular";
      Restart = "on-failure";
      RestartSec = 3;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  # Clipboard history auto-wipe every 5 hours
  systemd.user.services.cliphist-wipe = {
    Unit.Description = "Wipe cliphist clipboard history";
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.cliphist}/bin/cliphist wipe";
    };
  };

  systemd.user.timers.cliphist-wipe = {
    Unit.Description = "Wipe cliphist clipboard history every 5 hours";
    Timer = {
      OnBootSec = "5h";
      OnUnitActiveSec = "5h";
    };
    Install.WantedBy = [ "timers.target" ];
  };

  # F4 mic activity LED.
  # Off by default. Only turns on when something is actively capturing from a microphone
  # (i.e. mic is "live"). Kernel audio-micmute trigger is detached in configuration.nix.
  systemd.user.services.mic-led = {
    Unit = {
      Description = "F4 mic activity LED (on only while mic is capturing)";
      After = [ "pipewire.service" "pipewire-pulse.service" "wireplumber.service" ];
      PartOf = [ "pipewire.service" ];
    };
    Service = {
      ExecStart = "${pkgs.writeShellScript "mic-led" ''
        LED=/sys/class/leds/platform::micmute/brightness

        update() {
          # Any active source-outputs mean at least one app is actually recording from a mic.
          if ${pkgs.pulseaudio}/bin/pactl list source-outputs 2>/dev/null | grep -q 'Source Output #'; then
            echo 1 > "$LED"
          else
            echo 0 > "$LED"
          fi
        }

        update
        ${pkgs.pulseaudio}/bin/pactl subscribe | while IFS= read -r line; do
          case "$line" in
            *"on source"*|*"on source-output"*) update ;;
          esac
        done
      ''}";
      Restart = "on-failure";
      RestartSec = 3;
    };
    Install.WantedBy = [ "default.target" ];
  };

  # Screenshot script: region select → save + clipboard
  home.file.".local/bin/screenshot" = {
    executable = true;
    text = ''
      #!/usr/bin/env bash
      DIR="$HOME/Pictures/Screenshots"
      mkdir -p "$DIR"
      FILE="$DIR/$(date +%Y%m%d-%H%M%S).png"

      grim -g "$(slurp)" "$FILE" || exit 1
      wl-copy < "$FILE"
    '';
  };

  # Wallpaper / theme scripts — tracked in repo to survive rebuilds
  home.file.".local/bin/wallpaper" = {
    source = ./scripts/wallpaper;
    executable = true;
  };
  home.file."bin/theme-switch" = {
    source = ./scripts/theme-switch;
    executable = true;
  };
  home.file."bin/modus-shell" = {
    source = ./scripts/modus-shell;
    executable = true;
  };
  home.file."bin/style-mode" = {
    source = ./scripts/style-mode;
    executable = true;
  };
  home.file."bin/wallpaper-picker" = {
    source = ./scripts/wallpaper-picker;
    executable = true;
  };
  home.file."bin/wallpaper-browser" = {
    source = ./scripts/wallpaper-browser;
    executable = true;
  };
  home.file.".local/bin/workspace-setup" = {
    source = ./scripts/workspace-setup;
    executable = true;
  };

  # Dev terminal launcher for boot: ghostty + tmux with fixed layout.
  # Workspace 2 target is set via Hyprland exec-once rule.
  # Tabs: 0=plain shell, 1=claude (code), 2=nvim
  home.file.".local/bin/ghostty-dev" = {
    executable = true;
    text = ''
      #!/usr/bin/env bash
      # ghostty-dev — launch (or attach) ghostty running the standard dev tmux session.
      # On first creation: window 0 "term" (plain), 1 "claude", 2 "nvim".
      set -euo pipefail

      SESSION="main"

      if ! tmux has-session -t "$SESSION" 2>/dev/null; then
        tmux new-session -d -s "$SESSION" -n term
        tmux new-window -t "$SESSION:1" -n claude "claude"
        tmux new-window -t "$SESSION:2" -n nvim "nvim"
        tmux select-window -t "$SESSION:0"
      fi

      exec alacritty -e tmux attach-session -t "$SESSION"
    '';
  };

  home.file."bin/power-profile-picker" = {
    source = ./scripts/power-profile-picker;
    executable = true;
  };
  # Wrapper that spoofs XDG_CURRENT_DESKTOP=GNOME so GNOME Settings launches on
  # Hyprland (stock "Settings" launcher + all panels: Wi-Fi, Bluetooth, etc.).
  home.file."bin/gnome-control-center" = {
    source = ./scripts/gnome-control-center;
    executable = true;
  };
  home.file."bin/charge-toggle" = {
    source = ./scripts/charge-toggle;
    executable = true;
  };
  home.file."bin/battery" = {
    source = ./scripts/battery;
    executable = true;
  };

  # Fortune quote database
  home.file.".local/share/fortune/void".source = ./fortune-void;

  # Regenerate fortune .dat index after activation
  home.activation.fortune-index = lib.hm.dag.entryAfter ["writeBoundary"] ''
    ${pkgs.fortune}/bin/strfile -c % ${config.home.homeDirectory}/.local/share/fortune/void ${config.home.homeDirectory}/.local/share/fortune/void.dat > /dev/null 2>&1 || true
  '';


  # GNOME Settings launcher visible in rofi. The stock org.gnome.Settings entry
  # has OnlyShowIn=GNOME, so rofi hides it on Hyprland — provide our own (the
  # ~/bin/gnome-control-center wrapper supplies the GNOME desktop spoof).
  xdg.desktopEntries.settings = {
    name = "Settings";
    comment = "System settings — Wi-Fi, Bluetooth, sound, displays, power";
    # Spoof inline: rofi launches this without ~/bin in PATH, so the wrapper
    # wouldn't be found — set XDG_CURRENT_DESKTOP here directly.
    exec = "env XDG_CURRENT_DESKTOP=GNOME gnome-control-center";
    icon = "org.gnome.Settings";
    terminal = false;
    categories = [ "Settings" "System" ];
    settings.Keywords = "settings;preferences;control;wifi;bluetooth;sound;display;power;";
  };

  # Hide uuctl (UWSM's systemd-user-unit dmenu tool) from the launcher — not
  # used. Override the stock uuctl.desktop with NoDisplay; our user-profile
  # copy precedes UWSM's in XDG_DATA_DIRS.
  xdg.desktopEntries.uuctl = {
    name = "uuctl";
    exec = "uuctl";
    noDisplay = true;
  };

  # Upstream Telegram (~/.local/opt/Telegram, steam-run wrapper). Lives in
  # ~/.local/share/applications (not the HM profile) so rofi always sees it.
  # TryExec must be an absolute path — rofi's drun mode checks it against a
  # minimal PATH that doesn't include ~/.local/bin.
  # Telegram's self-updater drops hashed .desktop files on each update;
  # cleanTelegramDesktopDuplicates removes only those duplicates.
  home.file.".local/share/applications/org.telegram.desktop.desktop".text = ''
    [Desktop Entry]
    Version=1.0
    Name=Telegram
    Comment=New era of messaging
    TryExec=${config.home.homeDirectory}/.local/bin/telegram-desktop
    Exec=${config.home.homeDirectory}/.local/bin/telegram-desktop -- %U
    Icon=org.telegram.desktop
    Terminal=false
    StartupWMClass=TelegramDesktop
    Type=Application
    Categories=Chat;Network;InstantMessaging;Qt;
    MimeType=x-scheme-handler/tg;x-scheme-handler/tonsite;
    Keywords=tg;chat;im;messaging;messenger;sms;tdesktop;
  '';

  home.activation.cleanTelegramDesktopDuplicates = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    rm -f ${config.home.homeDirectory}/.local/share/applications/org.telegram.desktop._*.desktop
  '';

  # This value determines the Home Manager release that your
  # configuration is compatible with. This helps avoid breakage
  # when a new Home Manager release introduces backwards
  # incompatible changes.
  #
  # You can update Home Manager without changing this value. See
  # the Home Manager release notes for a list of state version
  # changes in each release.
  home.stateVersion = "25.11";

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
