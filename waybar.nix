{ config, lib, pkgs, ... }:

{
  programs.waybar = {
    enable = true;
    settings = {
      mainBar = {
        layer = "top";
        position = "top";
        height = 40;
        spacing = 8;
        margin-top = 6;
        margin-left = 10;
        margin-right = 10;

        modules-left = [ "custom/nixos" "hyprland/workspaces" ];
        modules-center = [ "clock" ];
        modules-right = [ "temperature" "memory" ];

        "custom/nixos" = {
          format = " ";
          tooltip = false;
        };

        "hyprland/workspaces" = {
          format = "{id}";
          on-click = "activate";
          sort-by-number = true;
        };

        clock = {
          format = "{:%a %b %d  %I:%M %p}";
          tooltip-format = "{:%Y-%m-%d}";
        };

        temperature = {
          format = " {temperatureC}°C";
          critical-threshold = 80;
          format-critical = " {temperatureC}°C";
        };

        memory = {
          format = " {percentage}%";
          interval = 5;
        };
      };
    };

    style = ''
      /* ── Catppuccin Mocha ──────────────────────────── */
      @define-color base      #1e1e2e;
      @define-color mantle    #181825;
      @define-color crust     #11111b;
      @define-color surface0  #313244;
      @define-color surface1  #45475a;
      @define-color surface2  #585b70;
      @define-color overlay0  #6c7086;
      @define-color text      #cdd6f4;
      @define-color subtext0  #a6adc8;
      @define-color lavender  #b4befe;
      @define-color blue      #89b4fa;
      @define-color sapphire  #74c7ec;
      @define-color green     #a6e3a1;
      @define-color yellow    #f9e2af;
      @define-color peach     #fab387;
      @define-color red       #f38ba8;
      @define-color mauve     #cba6f7;
      @define-color pink      #f5c2e7;
      @define-color flamingo  #f2cdcd;
      @define-color rosewater #f5e0dc;

      /* ── Global ────────────────────────────────────── */
      * {
        font-family: "JetBrainsMono Nerd Font", monospace;
        font-size: 14px;
        border: none;
        border-radius: 0;
        min-height: 0;
      }

      window#waybar {
        background: transparent;
        color: @text;
      }

      /* ── Pill-style modules ────────────────────────── */
      #custom-nixos,
      #workspaces,
      #clock,
      #temperature,
      #memory {
        background: @base;
        border-radius: 20px;
        padding: 4px 14px;
        margin: 4px 2px;
      }

      /* ── NixOS logo ────────────────────────────────── */
      #custom-nixos {
        color: @sapphire;
        font-size: 18px;
        padding: 4px 12px;
      }

      /* ── Workspaces ────────────────────────────────── */
      #workspaces button {
        color: @overlay0;
        padding: 0 6px;
        border-radius: 20px;
        background: transparent;
      }

      #workspaces button.active {
        color: @lavender;
        background: @surface0;
      }

      #workspaces button:hover {
        color: @text;
        background: @surface1;
      }

      /* ── Clock ─────────────────────────────────────── */
      #clock {
        color: @lavender;
      }

      /* ── Temperature ───────────────────────────────── */
      #temperature {
        color: @green;
      }

      #temperature.critical {
        color: @red;
      }

      /* ── Memory ────────────────────────────────────── */
      #memory {
        color: @peach;
      }
    '';
  };
}
