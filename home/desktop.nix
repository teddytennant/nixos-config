{ config, pkgs, ... }:

let
  link = path: config.lib.file.mkOutOfStoreSymlink
    "${config.home.homeDirectory}/nixos/dotfiles/${path}";
in
{
  home.packages = with pkgs; [
    ghostty
    # rex client: sessions in a title-bar menu, no sidebar. see pkgs/.
    (pkgs.callPackage ../pkgs/rex-gpui.nix {
      libghostty-vt = pkgs.callPackage ../pkgs/libghostty-vt.nix { };
    })
    waybar rofi mako hyprlock swayidle
    wl-clipboard cliphist grim slurp
    brightnessctl playerctl pavucontrol
    networkmanagerapplet impala bluetui
    libnotify

    brave
    signal-desktop
    obsidian
    nautilus
    zed-editor
    vlc
  ];

  xdg.configFile = {
    "hypr/hyprland.lua".source = link "hypr/hyprland.lua";
    "hypr/hyprlock.conf".source = link "hypr/hyprlock.conf";
    "ghostty".source = link "ghostty";
    "waybar".source = link "waybar";
    "rofi".source = link "rofi";
    "mako".source = link "mako";
    "btop/themes".source = link "btop/themes";
  };

  # scripts in ../bin (menus, screenshot, volume, jail, llm): all wayland or
  # linux. recursive so other things can live in ~/.local/bin too.
  home.file.".local/bin" = {
    source = ../bin;
    recursive = true;
  };

  services.hyprpolkitagent.enable = true;

  # dark everything
  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";
  gtk = {
    enable = true;
    theme.name = "Adwaita-dark";
  };
  home.pointerCursor = {
    enable = true;
    name = "Adwaita";
    package = pkgs.adwaita-icon-theme;
    size = 24;
    gtk.enable = true;
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "brave-browser.desktop";
      "x-scheme-handler/http" = "brave-browser.desktop";
      "x-scheme-handler/https" = "brave-browser.desktop";
      "inode/directory" = "org.gnome.Nautilus.desktop";
    };
  };
}
