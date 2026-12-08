# Every mac gets this. Nix does the cli and the settings; homebrew does the
# apps, because that's where mac apps actually live.
{ user, inputs, ... }:

{
  imports = [ inputs.nix-index-database.darwinModules.nix-index ];

  home-manager.users.${user}.imports = [ ../home/darwin.nix ];

  # nix itself comes from the determinate installer, which owns the daemon and
  # /etc/nix/nix.conf (flakes are already on). nix-darwin keeps its hands off.
  nix.enable = false;

  system.primaryUser = user;
  users.users.${user}.home = "/Users/${user}";

  # touch id for sudo, like the fingerprint reader on the p14s
  security.pam.services.sudo_local.touchIdAuth = true;

  programs.nix-index-database.comma.enable = true;

  # what's already set on this mac, written down so a new one matches
  system.defaults = {
    dock.autohide = true;
    dock.tilesize = 16;
    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";
      KeyRepeat = 2;
      InitialKeyRepeat = 15;
      ApplePressAndHoldEnabled = false;
    };
  };

  # caps -> control on every keyboard. on the steelseries board (1038:1640)
  # also swap cmd and option on both sides so it matches the laptop. hidutil
  # forgets on reboot, hence an agent instead of a setting.
  launchd.user.agents.capslock-control.serviceConfig = {
    RunAtLoad = true;
    ProgramArguments = [ "/bin/sh" "-c" ''
      /usr/bin/hidutil property --set '{"UserKeyMapping":[{"HIDKeyboardModifierMappingSrc":0x700000039,"HIDKeyboardModifierMappingDst":0x7000000E0}]}'
      /usr/bin/hidutil property --matching '{"VendorID":0x1038,"ProductID":0x1640}' --set '{"UserKeyMapping":[{"HIDKeyboardModifierMappingSrc":0x700000039,"HIDKeyboardModifierMappingDst":0x7000000E0},{"HIDKeyboardModifierMappingSrc":0x7000000E3,"HIDKeyboardModifierMappingDst":0x7000000E2},{"HIDKeyboardModifierMappingSrc":0x7000000E2,"HIDKeyboardModifierMappingDst":0x7000000E3},{"HIDKeyboardModifierMappingSrc":0x7000000E7,"HIDKeyboardModifierMappingDst":0x7000000E6},{"HIDKeyboardModifierMappingSrc":0x7000000E6,"HIDKeyboardModifierMappingDst":0x7000000E7}]}'
    '' ];
  };

  homebrew = {
    enable = true;
    # "none" leaves anything not listed here alone. Switch to "zap" once this
    # list is the whole truth, and brew will remove whatever isn't on it.
    onActivation.cleanup = "none";
  };
}
