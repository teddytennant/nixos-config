{ config, lib, pkgs, ... }:

{
  wayland.windowManager.hyprland = {
    enable = true;
    settings = {
      # ── Monitors ──────────────────────────────────────────────
      monitor = [ ", preferred, auto, 1" ];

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
        "col.active_border" = "$lavender";
        "col.inactive_border" = "$overlay0";
        layout = "dwindle";
      };

      # ── Decoration ────────────────────────────────────────────
      decoration = {
        rounding = 0;
        active_opacity = 1.0;
        inactive_opacity = 0.92;
        blur = {
          enabled = true;
          size = 3;
          passes = 1;
          new_optimizations = true;
        };
        shadow = {
          enabled = true;
          range = 12;
          render_power = 3;
          color = "$crust";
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
          "windows, 1, 4, ease, slide"
          "windowsOut, 1, 4, easeOut, slide"
          "fade, 1, 4, ease"
          "workspaces, 1, 4, ease, slide"
        ];
      };

      # ── Input ─────────────────────────────────────────────────
      input = {
        follow_mouse = 1;
        sensitivity = 0;
        natural_scroll = true;
      };

      # ── Dwindle layout ────────────────────────────────────────
      dwindle = {
        pseudotile = true;
        preserve_split = true;
      };

      # ── Keybinds ──────────────────────────────────────────────
      "$mod" = "SUPER";

      bind = [
        "$mod, Return, exec, ghostty"
        "$mod, Space, exec, rofi -show drun -show-icons -auto-select"
        "$mod, Q, killactive,"
        "$mod SHIFT, E, exit,"
        "$mod, F, fullscreen,"
        "$mod, bracketleft, togglefloating,"
        "$mod, P, pseudo,"
        "$mod, S, togglesplit,"
        "$mod, C, exec, wtype -M ctrl -P c -p c -m ctrl"
        "$mod, V, exec, wtype -M ctrl -P v -p v -m ctrl"
        "$mod, B, exec, brave"

        # Move focus
        "$mod, H, movefocus, l"
        "$mod, L, movefocus, r"
        "$mod, K, movefocus, u"
        "$mod, J, movefocus, d"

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

        # Screenshot (region select → clipboard)
        "CTRL SHIFT, 4, exec, grim -g \"$(slurp)\" - | wl-copy"

        # Lock screen
        "CTRL ALT, Q, exec, hyprlock"

        # Scroll through workspaces
        "$mod, mouse_down, workspace, e+1"
        "$mod, mouse_up, workspace, e-1"
      ];

      # Volume / media (triggers swayosd overlay)
      bindel = [
        ", XF86AudioRaiseVolume, exec, swayosd-client --output-volume raise"
        ", XF86AudioLowerVolume, exec, swayosd-client --output-volume lower"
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
        "waybar"
        "swww-daemon && sleep 1 && swww img ~/wallpaper.webp"
      ];

      # ── Window rules ─────────────────────────────────────────
      windowrule = [
        "opacity 0.90 0.85, match:class brave-browser"
        "float on, match:class bluetooth-tui"
        "size 600 400, match:class bluetooth-tui"
        "center on, match:class bluetooth-tui"
        "float on, match:class wifi-tui"
        "size 600 400, match:class wifi-tui"
        "center on, match:class wifi-tui"
      ];

      # ── Misc ──────────────────────────────────────────────────
      misc = {
        disable_hyprland_logo = true;
        disable_splash_rendering = true;
      };
    };
  };
}
