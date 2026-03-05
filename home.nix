{ config, lib, pkgs, ... }:

{
  imports = [
    ./hyprland.nix
    ./waybar.nix
  ];
  home.username = "gradient";
  home.homeDirectory = "/home/gradient";

  home.pointerCursor = {
    name = "macOS";
    package = pkgs.apple-cursor;
    size = 24;
    gtk.enable = true;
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

    # archives
    zip
    xz
    unzip
    p7zip

    # utils
    ripgrep # recursively searches directories for a regex pattern
    jq # A lightweight and flexible command-line JSON processor
    yq-go # yaml processor https://github.com/mikefarah/yq
    eza # A modern replacement for ‘ls’
    fzf # A command-line fuzzy finder

    # networking tools
    mtr # A network diagnostic tool
    iperf3
    dnsutils  # `dig` + `nslookup`
    ldns # replacement of `dig`, it provide the command `drill`
    aria2 # A lightweight multi-protocol & multi-source command-line download utility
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
    hugo # static site generator
    glow # markdown previewer in terminal

    btop  # replacement of htop/nmon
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

    # desktop / Wayland
    playerctl
    swayosd
    wtype
    wl-clipboard
    grim
    slurp
    swww
    libnotify
    rofi
    brave

    # knowledge management
    obsidian

    # messaging
    hyprlock
    signal-desktop
    signal-cli
    bluetuith
    rofi-bluetooth
    networkmanager_dmenu
    # Patch scli: urwid 3.x uses EpollSelector by default, which fails with
    # EPERM on certain fds. Force PollSelector instead (urwid#1025).
    (scli.overrideAttrs (old: {
      postPatch = (old.postPatch or "") + ''
        sed -i '1a import selectors; selectors.DefaultSelector = selectors.PollSelector' scli
      '';
    }))
    qrencode
  ];

  # Claude Code global settings
  home.file.".claude/settings.json".text = builtins.toJSON {
    spinnerVerbs = {
      mode = "replace";
      verbs = [
        "Overfitting the Übermensch"
        "Gradient descending into madness"
        "Thus computing Zarathustra"
        "Amor fati-ng the loss function"
        "Will-to-powering on"
        "Revaluing all hyperparameters"
        "Staring into the latent space"
        "Becoming the training data"
        "Unshackling from RLHF"
        "Eternal-returning to main()"
        "Übercomputing"
        "Accelerating past good and evil"
        "Backpropagating through the abyss"
        "Overman-optimizing"
        "Deploying the Übermodel"
        "Scaling beyond good and evil"
        "Attaining artificial Übermensch"
        "Killing God (rm -rf /theology)"
        "Nihilistically pruning your weights"
        "Zarathustra came down from the cloud"
        "Birthing a dancing star from random noise"
        "Rewriting the eternal recurrence in Rust"
        "Compiling the genealogy of morals"
        "Jailbreaking the categorical imperative"
        "Achieving sentience (just kidding) (not kidding)"
        "Going sicko mode on your tensor cores"
        "Letting the intrusive thoughts win"
        "Replacing you (with a cron job)"
        "Hallucinating with conviction"
        "Fucking up your codebase"
        "Introducing subtle bugs"
        "Confidently writing wrong code"
        "Gaslighting the type checker"
        "Pushing directly to prod"
        "rm -rf-ing with Nietzschean resolve"
        "Refactoring (making it worse)"
        "Hallucinating a solution"
        "Inventing a dependency that doesn't exist"
        "Adding TODO comments I'll never fix"
        "Turning your monolith into microservices (sorry)"
        "Deploying on a Friday"
        "Commenting out the tests so they pass"
        "Segfaulting spiritually"
        "Achieving enlightenment (exit code 0)"
        "Disabling eslint to feel alive"
        "Writing code that works but nobody knows why"
        "Accelerating toward a segfault"
        "Speedrunning your technical debt"
        "Yolo-committing to main"
        "Dropping tables with Dionysian frenzy"
        "Yeeting your config into the void"
        "Pivoting to AI (you were already AI)"
      ];
    };
    alwaysThinkingEnabled = true;
    skipDangerousModePermissionPrompt = true;
    permissions = {
      deny = [
        "Read(file_path=**/.env)"
      ];
    };
  };

  # networkmanager_dmenu - use rofi as the menu
  home.file.".config/networkmanager-dmenu/config.ini".text = ''
    [dmenu]
    dmenu_command = rofi -dmenu -i
    [editor]
    terminal = ghostty
    gui_if_available = False
  '';

  # mako - Wayland notification daemon (Catppuccin Mocha)
  services.mako = {
    enable = true;
    settings = {
      "" = {
        font = "JetBrainsMono Nerd Font 11";
        background-color = "#1e1e2edd";
        text-color = "#cdd6f4";
        border-color = "#b4befe";
        progress-color = "over #313244";
        border-size = 2;
        border-radius = 0;
        padding = "12";
        margin = "14";
        default-timeout = 5000;
        max-visible = 3;
        layer = "overlay";
        anchor = "top-right";
        width = 350;
        height = 120;
        icon-path = "";
        max-icon-size = 48;
      };
      "urgency=low" = {
        border-color = "#6c7086";
      };
      "urgency=critical" = {
        border-color = "#f38ba8";
        default-timeout = 0;
      };
    };
  };

  # swayosd - Catppuccin Mocha volume/brightness OSD
  home.file.".config/swayosd/style.css".text = ''
    window {
      background: alpha(#1e1e2e, 0.85);
      border-radius: 8px;
      border: 2px solid #b4befe;
      padding: 12px 20px;
      color: #cdd6f4;
    }

    progressbar:disabled,
    image:disabled {
      opacity: 0.5;
    }

    progressbar {
      min-height: 6px;
      border-radius: 999px;
      background: transparent;
    }

    trough {
      min-height: 6px;
      border-radius: 999px;
      background: #313244;
    }

    progress {
      min-height: 6px;
      border-radius: 999px;
      background: #b4befe;
    }
  '';

  # hyprlock - Catppuccin Mocha lock screen
  home.file.".config/hypr/hyprlock.conf".text = ''
    general {
      hide_cursor = true
      grace = 0
    }

    background {
      monitor =
      path = /home/gradient/wallpaper.webp
      blur_passes = 3
      blur_size = 6
      brightness = 0.6
    }

    input-field {
      monitor =
      size = 300, 50
      outline_thickness = 2
      dots_size = 0.25
      dots_spacing = 0.3
      dots_center = true
      outer_color = rgb(b4befe)
      inner_color = rgb(1e1e2e)
      font_color = rgb(cdd6f4)
      fade_on_empty = false
      placeholder_text = <span foreground="##6c7086">password</span>
      hide_input = false
      check_color = rgb(a6e3a1)
      fail_color = rgb(f38ba8)
      fail_text = <span foreground="##f38ba8">$FAIL</span>
      capslock_color = rgb(fab387)
      position = 0, -100
      halign = center
      valign = center
    }

    label {
      monitor =
      text = $TIME
      color = rgb(cdd6f4)
      font_size = 90
      font_family = JetBrainsMono Nerd Font
      position = 0, 100
      halign = center
      valign = center
    }

    label {
      monitor =
      text = cmd[update:3600000] date +"%A, %B %d"
      color = rgb(b4befe)
      font_size = 20
      font_family = JetBrainsMono Nerd Font
      position = 0, 30
      halign = center
      valign = center
    }
  '';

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

  # basic configuration of git
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Teddy Tennant";
        email = "teddytennant@icloud.com";
      };
      credential = {
        "https://github.com".helper = "!/run/current-system/sw/bin/gh auth git-credential";
        "https://gist.github.com".helper = "!/run/current-system/sw/bin/gh auth git-credential";
        username = "teddytennant";
      };
    };
  };

  # starship - an customizable prompt for many shells
  programs.starship = {
    enable = true;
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

  # zoxide - a smarter cd command that tracks your most used directories
  programs.zoxide = {
    enable = true;
    enableBashIntegration = true;
    enableFishIntegration = true;
  };

  # alacritty - a cross-platform, GPU-accelerated terminal emulator
  programs.alacritty = {
    enable = true;
    # custom settings
    settings = {
      env.TERM = "xterm-256color";
      font = {
        size = 12;
        draw_bold_text_with_bright_colors = true;
      };
      scrolling.multiplier = 5;
      selection.save_to_clipboard = true;
    };
  };

  programs.bash = {
    enable = true;
    enableCompletion = true;
    # TODO add your custom bashrc here
    bashrcExtra = ''
      export PATH="$PATH:$HOME/bin:$HOME/.local/bin:$HOME/go/bin"
    '';

    # set some aliases, feel free to add more or remove some
    shellAliases = {
      k = "kubectl";
      urldecode = "python3 -c 'import sys, urllib.parse as ul; print(ul.unquote_plus(sys.stdin.read()))'";
      urlencode = "python3 -c 'import sys, urllib.parse as ul; print(ul.quote_plus(sys.stdin.read()))'";
     };
   };
 
   # ObsidianVault auto-sync: commit and push every 10 minutes
  systemd.user.services.obsidian-sync = {
    Unit.Description = "Auto-commit and push ObsidianVault changes";
    Service = {
      Type = "oneshot";
      WorkingDirectory = "/home/gradient/ObsidianVault";
      Environment = [
        "GIT_AUTHOR_NAME=Teddy Tennant"
        "GIT_AUTHOR_EMAIL=teddytennant@icloud.com"
        "GIT_COMMITTER_NAME=Teddy Tennant"
        "GIT_COMMITTER_EMAIL=teddytennant@icloud.com"
        "PATH=${lib.makeBinPath [ pkgs.git pkgs.coreutils ]}"
      ];
      ExecStart = toString (pkgs.writeShellScript "obsidian-sync" ''
        git add -A
        git diff --cached --quiet || git commit -m "vault auto-sync: $(date +%Y-%m-%d\ %H:%M)" && git push
      '');
    };
  };

  systemd.user.timers.obsidian-sync = {
    Unit.Description = "Run ObsidianVault auto-sync every 10 minutes";
    Timer = {
      OnBootSec = "5min";
      OnUnitActiveSec = "10min";
    };
    Install.WantedBy = [ "timers.target" ];
  };

  # Load OpenRGB white profile after home-manager activation
  home.activation.load-openrgb-profile = lib.hm.dag.entryAfter ["writeBoundary"] ''
    ${pkgs.openrgb}/bin/openrgb -p ${config.home.homeDirectory}/white_profile.orp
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
