{ config, lib, pkgs, ... }:

{
  # Seed ~/.config/hypr/theme.conf with catppuccin defaults if it doesn't
  # already exist. theme-switch (scripts/theme-switch) overwrites this file
  # on every theme change; hyprland sources it via extraConfig below so
  # border + shadow colors follow the theme selector across restarts.
  home.activation.seedHyprTheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    THEME_CONF="$HOME/.config/hypr/theme.conf"
    if [ ! -f "$THEME_CONF" ]; then
      mkdir -p "$(dirname "$THEME_CONF")"
      cat > "$THEME_CONF" <<'EOF'
# Managed by scripts/theme-switch — edits here are overwritten.
general:col.active_border = rgb(b4befe)
general:col.inactive_border = rgb(6c7086)
decoration:shadow:color = rgb(11111b)
EOF
    fi
  '';

  # Seed ~/.config/hypr/workspace-rules.conf empty if missing. workspace-setup
  # (~/.local/bin/workspace-setup) regenerates it with per-monitor
  # `workspace = N, monitor:X, persistent:true` rules based on the connected
  # displays. hyprland sources it via extraConfig below so the workspace→monitor
  # bindings are part of the config and survive `hyprctl reload` — otherwise a
  # reload (every nixos-rebuild / theme-switch) wipes the runtime-only rules and
  # Super+N briefly opens the target workspace on the *current* monitor instead
  # of switching to its home monitor. Seeded empty (not with a fixed 3-monitor
  # layout) so an undocked laptop doesn't spawn 10 persistent workspaces.
  home.activation.seedHyprWorkspaceRules = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    WS_CONF="$HOME/.config/hypr/workspace-rules.conf"
    if [ ! -f "$WS_CONF" ]; then
      mkdir -p "$(dirname "$WS_CONF")"
      cat > "$WS_CONF" <<'EOF'
# Managed by ~/.local/bin/workspace-setup — edits here are overwritten.
EOF
    fi
  '';

  # Seed ~/.config/hypr/style.conf with default-mode decoration values if
  # missing. style-mode (scripts/style-mode) overwrites this file when
  # toggling between default / zen / boring; boring is the geohot-style
  # zero-gaps zero-borders brutalist mode (also reachable via Super+T).
  # hyprland sources it after theme.conf so decoration overrides win.
  home.activation.seedHyprStyle = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    STYLE_CONF="$HOME/.config/hypr/style.conf"
    if [ ! -f "$STYLE_CONF" ]; then
      mkdir -p "$(dirname "$STYLE_CONF")"
      cat > "$STYLE_CONF" <<'EOF'
# Managed by scripts/style-mode — edits here are overwritten.
# Mode: default
general:border_size = 2
general:gaps_in = 8
general:gaps_out = 14
decoration:rounding = 6
decoration:active_opacity = 1.0
decoration:inactive_opacity = 1.0
decoration:dim_inactive = false
decoration:dim_strength = 0.5
decoration:blur:size = 6
decoration:blur:passes = 2
decoration:blur:xray = true
decoration:shadow:range = 12
decoration:shadow:render_power = 3
decoration:shadow:scale = 1.0
cursor:inactive_timeout = 5
EOF
    fi
  '';

  # Seed ~/.config/hypr/monitors.conf empty if missing. nwg-displays (Super+D)
  # overwrites this file with the monitor = ... lines for the current layout.
  # hyprland sources it via extraConfig below, *after* the static monitor block
  # in settings, so whatever nwg-displays writes wins over the defaults while an
  # un-configured machine still falls back to the static layout.
  home.activation.seedHyprMonitors = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    MON_CONF="$HOME/.config/hypr/monitors.conf"
    if [ ! -f "$MON_CONF" ]; then
      mkdir -p "$(dirname "$MON_CONF")"
      cat > "$MON_CONF" <<'EOF'
# Managed by nwg-displays (Super+D) — edits here are overwritten.
EOF
    fi
  '';

  wayland.windowManager.hyprland = {
    enable = true;
    # hyprview: macOS Expose-style overview — a FLAT spread of every individual
    # window (not hyprexpo's workspace grid). Bound to F4 below as "toggle all".
    #
    # Upstream (yz778/hyprview) only targets Hyprland 0.51; this box runs 0.54.3.
    # hyprview-0.54-port.patch ports it forward (logging -> Log::logger, focus ->
    # Desktop::focusState(), string hookSystem events -> typed EventBus signals,
    # cursor API, header moves). The build needs include/hyprland/src on the
    # search path (some 0.54 headers use internal-relative includes) — supplied
    # via CPATH in preBuild. See hyprview/hyprview-0.54-port.patch.
    plugins = [
      (pkgs.hyprlandPlugins.mkHyprlandPlugin {
        pluginName = "hyprview";
        version = "0.54-port-unstable-2025-11-22";
        src = pkgs.fetchFromGitHub {
          owner = "yz778";
          repo = "hyprview";
          rev = "817c2543bbe6eff8d6ad40ebb4adf41c265762eb";
          hash = "sha256-nPSHF7kcVEwUIKTji9IiP1LPmkFxyaGakgAt9Ke1k9c=";
        };
        patches = [ ./hyprview/hyprview-0.54-port.patch ];
        dontUseCmakeConfigure = true;
        preBuild = ''
          export CPATH="${pkgs.hyprland.dev}/include/hyprland/src''${CPATH:+:$CPATH}"
        '';
        buildPhase = ''
          runHook preBuild
          make -C src all
          runHook postBuild
        '';
        installPhase = ''
          runHook preInstall
          mkdir -p $out/lib
          cp build/hyprview.so $out/lib/libhyprview.so
          runHook postInstall
        '';
        meta.description = "Hyprland flat window overview (Expose-style), ported to 0.54";
      })
    ];
    extraConfig = ''
      source = ~/.config/hypr/theme.conf
      source = ~/.config/hypr/style.conf
      source = ~/.config/hypr/workspace-rules.conf
      source = ~/.config/hypr/monitors.conf
    '';
    settings = {
      # ── Monitors ──────────────────────────────────────────────
      monitor = [
        "eDP-1, preferred, 0x0, 1.333333, cm, auto, sdrsaturation, 1.2"   # ThinkPad P14s 1920x1200 (16:10) → effective 1440x900
        "HDMI-A-1, preferred, 1440x0, 1"     # Samsung (right of scaled laptop)
        ", preferred, auto, 1"               # Catch-all for hotplugged displays
      ];

      # Workspaces are assigned dynamically by ~/.local/bin/workspace-setup
      # based on how many monitors are connected (see exec-once below).

      # ── Catppuccin Mocha palette ──────────────────────────────
      "$rosewater" = "rgb(f5e0dc)";
      "$flamingo"  = "rgb(f2cdcd)";
      "$pink"      = "rgb(f5c2e7)";
      "$mauve"     = "rgb(cba6f7)";
      "$red"       = "rgb(f38ba8)";
      "$maroon"    = "rgb(eba0ac)";
      "$peach"     = "rgb(fab387)";
      "$yellow"    = "rgb(f9e2af)";
      "$green"     = "rgb(a6e3a1)";
      "$teal"      = "rgb(94e2d5)";
      "$sky"       = "rgb(89dceb)";
      "$sapphire"  = "rgb(74c7ec)";
      "$blue"      = "rgb(89b4fa)";
      "$lavender"  = "rgb(b4befe)";
      "$text"      = "rgb(cdd6f4)";
      "$subtext1"  = "rgb(bac2de)";
      "$subtext0"  = "rgb(a6adc8)";
      "$overlay2"  = "rgb(9399b2)";
      "$overlay1"  = "rgb(7f849c)";
      "$overlay0"  = "rgb(6c7086)";
      "$surface2"  = "rgb(585b70)";
      "$surface1"  = "rgb(45475a)";
      "$surface0"  = "rgb(313244)";
      "$base"      = "rgb(1e1e2e)";
      "$mantle"    = "rgb(181825)";
      "$crust"     = "rgb(11111b)";

      # ── Environment ────────────────────────────────────────────
      env = [
        "XCURSOR_THEME,macOS"
        "XCURSOR_SIZE,24"
      ];

      # ── Cursor ─────────────────────────────────────────────────
      cursor = {
        inactive_timeout = 5;
      };

      # ── General ───────────────────────────────────────────────
      general = {
        gaps_in = 8;
        gaps_out = 14;
        border_size = 2;
        layout = "dwindle";
        # col.active_border / col.inactive_border are set from
        # ~/.config/hypr/theme.conf (see extraConfig below), so they
        # follow the theme selector (scripts/theme-switch).
      };

      # ── Decoration ────────────────────────────────────────────
      decoration = {
        rounding = 10;
        active_opacity = 1.0;
        inactive_opacity = 1.0;
        blur = {
          enabled = true;
          size = 6;
          passes = 2;
          new_optimizations = true;
          popups = true;
          xray = true;
        };
        shadow = {
          enabled = true;
          range = 12;
          render_power = 3;
          # shadow color is set from ~/.config/hypr/theme.conf
        };
      };

      # ── Animations ────────────────────────────────────────────
      animations = {
        enabled = true;
        bezier = [
          "ease, 0.25, 0.1, 0.25, 1.0"
          "easeOut, 0, 0, 0.58, 1.0"
        ];
        animation = [
          "windows, 0"
          "windowsOut, 0"
          "fade, 0"
          "workspaces, 0"
          "layers, 0"
        ];
      };

      # ── Input ─────────────────────────────────────────────────
      input = {
        follow_mouse = 1;
        sensitivity = 0;
        natural_scroll = true;
        touchpad = {
          natural_scroll = true;
          tap-to-click = true;
          disable_while_typing = true;
          scroll_factor = 0.7;
        };
      };

      # Disable touchpad while typing (laptop)
      gestures = {
        workspace_swipe = true;
        workspace_swipe_fingers = 3;
      };

      # ── Dwindle layout ────────────────────────────────────────
      dwindle = {
        pseudotile = true;
        preserve_split = true;
      };

      # ── Keybinds ──────────────────────────────────────────────
      "$mod" = "SUPER";

      # hyprview overview appearance (flat per-window spread; click a tile to focus)
      plugin = {
        hyprview = {
          margin = 16;
          border_width = 3;
          border_radius = 8;
          bg_dim = 0.5;                              # dim behind the overview
          active_border_color = "rgba(b4befeff)";    # theme lavender on focused tile
          inactive_border_color = "rgba(6c7086cc)";
          gesture_distance = 300;
          window_name_enabled = 1;                   # show app/title labels under tiles
          workspace_indicator_enabled = 0;           # ws id already in the name label
          window_name_font_size = 18;
        };
      };

      # hyprview overview — "toggle all" spreads every window across all workspaces
      # (macOS Expose). Bind both literal F4 and the mic-mute keysym the physical
      # F4 emits by default (FnLock off), so it works regardless of Fn state.
      bind = [
        ", F4, hyprview:toggle, all"
        ", XF86AudioMicMute, hyprview:toggle, all"
        "$mod, Return, exec, alacritty"
        "$mod, Space, exec, rofi -show drun -auto-select"
        "$mod ALT, Space, exec, $HOME/bin/power-menu"
        "$mod SHIFT, Space, exec, $HOME/bin/battery-menu"
        "$mod, Q, killactive,"
        "$mod SHIFT, E, exit,"
        "$mod, F, fullscreen, 0"
        "$mod SHIFT, F, fullscreen, 1"
        "$mod, bracketleft, togglefloating,"
        "$mod, P, pseudo,"
        "$mod, X, togglesplit,"

        # Scratchpad (hidden workspace)
        "$mod, S, togglespecialworkspace, magic"
        "$mod SHIFT, S, movetoworkspace, special:magic"
        "$mod, C, exec, wtype -M ctrl -P c -p c -m ctrl"
        "$mod, V, exec, wtype -M ctrl -P v -p v -m ctrl"
        "$mod, B, exec, brave-origin"
        "$mod, Z, exec, zeditor"
        "$mod, O, exec, obsidian"
        "$mod, W, exec, $HOME/.local/bin/wallpaper"
        "$mod SHIFT, W, exec, $HOME/bin/wallpaper-browser"
        "$mod, M, exec, $HOME/bin/system-menu"
        "$mod, D, exec, nwg-displays"
        "$mod SHIFT, R, exec, $HOME/bin/rotate-screen"

        # Move focus
        "$mod, H, movefocus, l"
        "$mod, L, movefocus, r"
        "$mod, K, movefocus, u"
        "$mod, J, movefocus, d"

        # Swap windows
        "$mod SHIFT, H, swapwindow, l"
        "$mod SHIFT, L, swapwindow, r"
        "$mod SHIFT, K, swapwindow, u"
        "$mod SHIFT, J, swapwindow, d"

        # Workspaces
        "$mod, 1, workspace, 1"
        "$mod, 2, workspace, 2"
        "$mod, 3, workspace, 3"
        "$mod, 4, workspace, 4"
        "$mod, 5, workspace, 5"
        "$mod, 6, workspace, 6"
        "$mod, 7, workspace, 7"
        "$mod, 8, workspace, 8"
        "$mod, 9, workspace, 9"
        "$mod, 0, workspace, 10"

        # Move window to workspace
        "$mod SHIFT, 1, movetoworkspace, 1"
        "$mod SHIFT, 2, movetoworkspace, 2"
        "$mod SHIFT, 3, movetoworkspace, 3"
        "$mod SHIFT, 4, movetoworkspace, 4"
        "$mod SHIFT, 5, movetoworkspace, 5"
        "$mod SHIFT, 6, movetoworkspace, 6"
        "$mod SHIFT, 7, movetoworkspace, 7"
        "$mod SHIFT, 8, movetoworkspace, 8"
        "$mod SHIFT, 9, movetoworkspace, 9"
        "$mod SHIFT, 0, movetoworkspace, 10"

        # Screenshot (region select → save + clipboard)
        "CTRL SHIFT, 4, exec, ~/.local/bin/screenshot"

        # Lock screen
        "CTRL ALT, Q, exec, pidof hyprlock || hyprlock"

        # Immediate poweroff
        "CTRL ALT SHIFT, P, exec, systemctl poweroff -i"

        # Clipboard history
        "$mod, bracketright, exec, $HOME/bin/clipboard-menu"

        # Theme switcher — rofi dmenu
        ''$mod, T, exec, printf 'catppuccin\ngrayscale\nmono\neverforest\nmodus\nboring\nboring-light' | rofi -dmenu -p 'theme' | xargs -r $HOME/bin/theme-switch''

        # Style mode toggle (default ↔ zen ↔ boring).
        # boring = geohot brutalist: gaps=0, borders=0, no blur/shadow/rounding.
        # Also directly selectable as "boring" from the Super+T theme menu.
        "$mod SHIFT, T, exec, $HOME/bin/style-mode"

        # Scroll through workspaces
        "$mod, mouse_down, workspace, e+1"
        "$mod, mouse_up, workspace, e-1"

        "$mod SHIFT, Return, exec, ghostty"
      ];

      # Expand active window in direction (hold to keep resizing).
      # resizeactive only accepts pixel deltas (e.g. "30 0"), not "l 30".
      binde = [
        "$mod ALT, H, resizeactive, -30 0"
        "$mod ALT, L, resizeactive, 30 0"
        "$mod ALT, K, resizeactive, 0 -30"
        "$mod ALT, J, resizeactive, 0 30"
      ];

      # Volume / media / brightness (triggers swayosd overlay)
      bindel = [
        ", XF86AudioRaiseVolume, exec, swayosd-client --output-volume raise"
        ", XF86AudioLowerVolume, exec, swayosd-client --output-volume lower"
        ", XF86MonBrightnessUp, exec, swayosd-client --brightness raise"
        ", XF86MonBrightnessDown, exec, swayosd-client --brightness lower"
      ];

      bindl = [
        ", XF86AudioMute, exec, swayosd-client --output-volume mute-toggle"
        ", XF86AudioPlay, exec, playerctl play-pause"
        ", XF86AudioNext, exec, playerctl next"
        ", XF86AudioPrev, exec, playerctl previous"
      ];

      # Move/resize with mouse
      bindm = [
        "$mod, mouse:272, movewindow"
        "$mod, mouse:273, resizewindow"
      ];

      # ── Autostart ─────────────────────────────────────────────
      exec-once = [
        "swayosd-server"
        "mako"
        "awww-daemon && sleep 1 && awww img ~/wallpapers/wallpaper-catppuccin.png --resize crop && cp ~/wallpapers/wallpaper-catppuccin.png /tmp/lock_bg.png"
        "wl-paste --type text --watch cliphist store"
        "wl-paste --type image --watch cliphist store"
        "telegram-desktop -startintray"
        "nm-applet --indicator"
        "$HOME/.local/bin/workspace-setup watch"
        "whisper-overlay overlay --hotkey KEY_F23"
        # Force the boring theme on every Hyprland login regardless of which
        # theme was last selected (theme-switch otherwise just persists the
        # last pick via theme.conf/style.conf). Runs last so it overrides the
        # wallpaper/waybar autostart above with boring's flat black chrome.
        "$HOME/bin/theme-switch boring"
      ];

      # ── Layer rules ──────────────────────────────────
      layerrule = [
        "noanim, rofi"
        "blur, waybar"
        "ignorealpha 0.3, waybar"
      ];

      # ── Window rules ─────────────────────────────────────────
      windowrule = [
        "opacity 1.0 1.0, match:class brave-browser"
        # Brave + Ghostty are fully opaque — blur behind them is invisible
        # work. Disabling blur on these is the biggest compositor win on
        # this machine. (Real classes: brave-origin, com.mitchellh.ghostty)
        "noblur, match:class:^(brave|brave-origin|brave-browser)$"
        "noblur, match:class:^com\\.mitchellh\\.ghostty$"
        # kitty (default terminal) runs translucent (background_opacity 0.80),
        # so it WANTS blur behind it — no noblur rule (boring theme is opaque,
        # where blur is invisible anyway, so leaving blur on costs nothing).
        "float on, match:class bluetooth-tui"
        "size 600 400, match:class bluetooth-tui"
        "center on, match:class bluetooth-tui"
        "float on, match:class wifi-tui"
        "size 600 400, match:class wifi-tui"
        "center on, match:class wifi-tui"
        "float on, match:class .pavucontrol-wrapped"
        "size 800 500, match:class .pavucontrol-wrapped"
        "center on, match:class .pavucontrol-wrapped"
        "float on, match:class system-tui"
        "size 750 520, match:class system-tui"
        "center on, match:class system-tui"
        "float on, match:class swayimg"
        "size 900 600, match:class swayimg"
        "center on, match:class swayimg"
        # Vibraphone practice tools (Carla, qpwgraph, Decent Sampler)
        "float on, match:class ^(carla|qpwgraph|decent-sampler)$"
        "size 1100 700, match:class ^(carla|qpwgraph|decent-sampler)$"
        "center on, match:class ^(carla|qpwgraph|decent-sampler)$"
        "float on, match:class dev.local.Termfilechooser"
        "size 1100 700, match:class dev.local.Termfilechooser"
        "center on, match:class dev.local.Termfilechooser"
        # IDSA (Unity/XWayland): Unity owns fullscreen itself via prefs (mode 1,
        # 1920x1200) + EWMH _NET_WM_STATE_FULLSCREEN. A Hyprland `fullscreen`
        # window-rule forced geometry over Unity's own state, so Unity kept
        # re-resizing its surface every frame to match its internal "windowed"
        # belief — that's where the flicker came from. We let Unity drive
        # fullscreen and only flag the surface opaque/no-blur for the compositor.
        "opaque, match:class:^IDSA_build_38_Linux_demo$"
        "noblur, match:class:^IDSA_build_38_Linux_demo$"
      ];

      # ── Misc ──────────────────────────────────────────────────
      misc = {
        disable_hyprland_logo = true;
        disable_splash_rendering = true;
        new_window_takes_over_fullscreen = 2;
        enable_swallow = false;
        # Wake displays from DPMS-off (power-menu "blank" option) on input.
        # Both default to false, so without these a blanked screen never wakes.
        key_press_enables_dpms = true;
        mouse_move_enables_dpms = true;
      };

      ecosystem = {
        no_update_news = true;
        no_donation_nag = true;
      };

      # XWayland apps render at native panel pixels (1920x1200) instead of the
      # 1.33-scaled logical 1440x900. Without this, XWayland tells clients the
      # desktop is "1440x900" and Unity-style launchers cap themselves there,
      # then the compositor upscales the result — that's the blurry low-res
      # look. With force_zero_scaling, XWayland clients see the real panel and
      # draw 1:1, so input coordinates also align with the rendered surface.
      xwayland = {
        force_zero_scaling = true;
      };

      debug = {
        suppress_errors = true;
      };
    };
  };
}
