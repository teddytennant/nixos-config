# Hyprland, the geohot way: black, no gaps, no animations. The dotfiles
# themselves live in ../dotfiles and are linked by ../home/desktop.nix.
{ pkgs, config, user, ... }:

{
  home-manager.users.${user}.imports = [ ../home/desktop.nix ];

  programs.hyprland.enable = true;
  programs.hyprland.withUWSM = true;

  services.greetd = {
    enable = true;
    settings.default_session = {
      user = "greeter";
      command = builtins.concatStringsSep " " [
        "${pkgs.tuigreet}/bin/tuigreet"
        "--time --remember --remember-session"
        "--sessions ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions"
        "--cmd 'uwsm start -- hyprland-uwsm.desktop'"
      ];
    };
  };
  security.pam.services.greetd.enableGnomeKeyring = true;
  security.pam.services.hyprlock = { };
  services.gnome.gnome-keyring.enable = true;

  # caps is control, everywhere (tty and greeter included).
  # right super -> f23 for push-to-talk on the external board.
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings.main = {
        capslock = "layer(control)";
        rightmeta = "f23";
      };
    };
  };

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };
  security.rtkit.enable = true;

  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;
  hardware.graphics.enable = true;

  programs.dconf.enable = true;
  services.udisks2.enable = true;
  services.gvfs.enable = true;
  services.printing.enable = true;

  xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  fonts.packages = with pkgs; [
    nerd-fonts.iosevka
    nerd-fonts.jetbrains-mono
    noto-fonts
    noto-fonts-color-emoji
  ];
}
