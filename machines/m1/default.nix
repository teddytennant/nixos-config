# MacBook Pro 16" (M1 Pro, 16GB) on Asahi. macOS stays on the other
# partition; hold the power button at boot to pick.
#
# No binary cache for the asahi kernel yet, so the first build compiles it.
# Takes a while on the machine itself; go get lunch.
{ inputs, user, ... }:

{
  imports = [
    ./hardware.nix
    inputs.apple-silicon.nixosModules.default
    ../../modules/desktop.nix
    ../../modules/ai.nix
  ];

  system.stateVersion = "26.05";

  hardware.asahi.enable = true;
  # firmware (wifi, camera calibration) is read off the ESP at boot. the asahi
  # installer put it there; rerun it from macOS to refresh it.
  boot.loader.efi.canTouchEfiVariables = false;

  # broadcom + wpa_supplicant = no WPA3. iwd works.
  networking.networkmanager.wifi.backend = "iwd";

  # retina panel at 2x; the notch rows are hidden by the driver
  home-manager.users.${user}.xdg.configFile."hypr/host.lua".text = ''
    hl.monitor({ output = "eDP-1", mode = "preferred", position = "0x0", scale = 2 })
  '';
}
