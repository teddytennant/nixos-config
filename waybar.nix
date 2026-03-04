{ config, lib, pkgs, ... }:

{
  programs.waybar = {
    enable = true;
    settings = {
      mainBar = {
        layer = "top";
        position = "top";
        height = 30;
        spacing = 0;

        modules-left = [ "hyprland/workspaces" ];
        modules-center = [ "clock" ];
        modules-right = [ "network" "bluetooth" "temperature" "memory" ];

        "hyprland/workspaces" = {
          format = "{id}";
          on-click = "activate";
          sort-by-number = true;
          persistent-workspaces = {
            "*" = 10;
          };
        };

        network = {
          format-wifi = "{essid}";
          format-disconnected = "offline";
          tooltip-format-wifi = "{signalStrength}% {ipaddr}";
        };

        bluetooth = {
          format-on = "bt on";
          format-off = "bt off";
          format-connected = "bt {device_alias}";
          tooltip-format-connected = "{device_enumerate}";
        };

        clock = {
          format = "{:%a %b %d  %I:%M %p}";
          tooltip-format = "{:%Y-%m-%d}";
        };

        temperature = {
          format = "{temperatureC}°C";
          critical-threshold = 80;
          format-critical = "{temperatureC}°C";
        };

        memory = {
          format = "{percentage}%";
          interval = 5;
        };
      };
    };

    style = ''
      @define-color base      #1e1e2e;
      @define-color surface0  #313244;
      @define-color surface2  #585b70;
      @define-color overlay0  #6c7086;
      @define-color blue      #89b4fa;
      @define-color text      #cdd6f4;
      @define-color subtext0  #a6adc8;
      @define-color lavender  #b4befe;
      @define-color green     #a6e3a1;
      @define-color peach     #fab387;
      @define-color red       #f38ba8;

      * {
        font-family: "JetBrainsMono Nerd Font", monospace;
        font-size: 13px;
        border: none;
        border-radius: 0;
        min-height: 0;
      }

      window#waybar {
        background: @base;
        color: @subtext0;
      }

      #workspaces,
      #clock,
      #temperature,
      #memory,
      #network,
      #bluetooth {
        background: transparent;
        padding: 0 10px;
      }

      #workspaces button {
        color: @surface2;
        padding: 0 5px;
        background: transparent;
      }

      #workspaces button.empty {
        color: @surface0;
      }

      #workspaces button.active {
        color: @lavender;
      }

      #workspaces button:hover {
        color: @text;
      }

      #clock {
        color: @text;
      }

      #temperature {
        color: @green;
      }

      #temperature.critical {
        color: @red;
      }

      #memory {
        color: @peach;
      }

      #network {
        color: @blue;
      }

      #bluetooth {
        color: @lavender;
      }
    '';
  };
}
