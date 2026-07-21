{ config, lib, pkgs, ... }:

{
  # Kill stray waybar processes before (re)starting to prevent duplicates
  home.file.".config/systemd/user/waybar.service.d/kill-strays.conf".text = ''
    [Service]
    ExecStartPre=-${pkgs.procps}/bin/pkill -9 -x .waybar-wrapped
  '';

  programs.waybar = {
    enable = true;
    settings = {
      mainBar = {
        layer = "top";
        position = "top";
        height = 30;
        spacing = 0;
        margin-top = 6;
        margin-left = 10;
        margin-right = 10;

        modules-left = [ "hyprland/workspaces" ];
        modules-center = [ "mpris" "clock" ];
        modules-right = [ "custom/dnd" "pulseaudio" "network" "bluetooth" "cpu" "memory" "battery" ];

        "hyprland/workspaces" = {
          format = "{icon}";
          format-icons = {
            empty = "○";
            default = "◉";
            active = "●";
            urgent = "●";
          };
          on-click = "activate";
          sort-by-number = true;
          all-outputs = false;
        };

        network = {
          format-wifi = "󰤨 {essid}";
          format-disconnected = "󰤭 offline";
          format-ethernet = "󰈀 {ipaddr}";
          tooltip-format-wifi = "{signalStrength}% {ipaddr}";
          # Click the wifi icon -> GNOME Settings Wi-Fi panel: live network list
          # (click to join), WPA2 password prompt, eduroam/802.1X form, and
          # saved-network management. nm-applet still runs headless (no tray
          # icon) to pop the captive-portal "Log in" notification.
          # Spoof XDG_CURRENT_DESKTOP inline (don't rely on the ~/bin wrapper
          # being in PATH); gnome-control-center otherwise exits on Hyprland.
          on-click = "env XDG_CURRENT_DESKTOP=GNOME gnome-control-center wifi";
        };

        bluetooth = {
          format-on = "󰂯";
          format-off = "󰂲";
          format-connected = "󰂱 {device_alias}";
          tooltip-format-connected = "{device_enumerate}";
          on-click = "ghostty --class=bluetooth-tui -e bluetui";
        };

        pulseaudio = {
          format = "{icon} {volume}%";
          format-muted = "󰝟 muted";
          format-icons = {
            default = [ "󰕿" "󰖀" "󰕾" ];
          };
          scroll-step = 5;
          on-click = "pavucontrol";
          on-click-right = "swayosd-client --output-volume mute-toggle";
          tooltip-format = "{desc} {volume}%";
        };

        cpu = {
          format = " {usage}%";
          interval = 5;
        };

        clock = {
          format = "󰥔 {:%a %b %d  %H:%M:%S}";
          interval = 1;
          tooltip-format = "{:%Y-%m-%d}";
        };


        memory = {
          format = "󰍛 {used:0.1f} GB";
          interval = 5;
        };

        mpris = {
          format = "󰎇 {artist} — {title}";
          format-paused = "󰏤 {artist} — {title}";
          max-length = 50;
          tooltip-format = "{artist} — {album} — {title}";
        };

        battery = {
          bat = "BAT0";
          interval = 30;
          states = {
            warning = 30;
            critical = 15;
          };
          format = "{icon} {capacity}%";
          format-charging = "󰂄 {capacity}%";
          format-plugged = "󰚥 {capacity}%";
          format-icons = [ "󰁺" "󰁻" "󰁼" "󰁽" "󰁾" "󰁿" "󰂀" "󰂁" "󰂂" "󰁹" ];
          tooltip-format = "{timeTo} — {power}W";
          on-click = "$HOME/bin/power-profile-picker";
        };

        "custom/dnd" = {
          exec = "makoctl mode | grep -q do-not-disturb && echo '{\"text\": \"󰂛\", \"class\": \"on\", \"tooltip\": \"Do Not Disturb: ON\"}' || echo '{\"text\": \"󰂚\", \"class\": \"off\", \"tooltip\": \"Do Not Disturb: OFF\"}'";
          on-click = "makoctl mode -t do-not-disturb; pkill -SIGRTMIN+1 waybar";
          return-type = "json";
          interval = 60;
          signal = 1;
        };

      };
    };

  };
}
