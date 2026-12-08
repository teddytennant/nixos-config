# Every linux machine gets this. Keep it boring. (the mac's is darwin.nix)
{ lib, pkgs, user, inputs, ... }:

{
  imports = [ inputs.nix-index-database.nixosModules.nix-index ];

  nix = {
    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      auto-optimise-store = true;
      warn-dirty = false;
    };
    channel.enable = false;
  };

  # nh does gc too, and keeps the last few generations instead of a date
  programs.nh = {
    enable = true;
    flake = "/home/${user}/nixos";
    clean.enable = true;
    clean.extraArgs = "--keep 10 --keep-since 14d";
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = lib.mkDefault true;
  boot.tmp.cleanOnBoot = true;

  time.timeZone = "America/New_York";
  i18n.defaultLocale = "en_US.UTF-8";

  users.users.${user} = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" "video" "input" ];
    # user services (rex) keep running after logout
    linger = true;
  };

  # sudo-rs: same sudo, less C. password stays on; agents run in `jail`.
  security.sudo.enable = false;
  security.sudo-rs.enable = true;

  # memory. learned the hard way: the kernel oom killer shows up after the
  # machine is already frozen. earlyoom kills the build, not the desktop.
  zramSwap.enable = true;
  zramSwap.memoryPercent = 50;
  services.earlyoom = {
    enable = true;
    freeMemThreshold = 5;
    freeSwapThreshold = 10;
    enableNotifications = true;
    extraArgs = [
      "-g"
      "--avoid" "^(Hyprland|waybar|systemd|cryptsetup|rex)$"
      "--prefer" "^(llama-server|node|python3?|cargo|rustc|zig|brave)$"
    ];
  };

  boot.kernel.sysctl = {
    "vm.swappiness" = 180; # zram is cheap, use it
    "vm.page-cluster" = 0;
    "net.core.default_qdisc" = "cake";
    "net.ipv4.tcp_congestion_control" = "bbr";
    # no pushing keystrokes into someone else's tty
    "dev.tty.legacy_tiocsti" = 0;
    "kernel.kptr_restrict" = 2;
  };

  services.fstrim.enable = true;
  services.fwupd.enable = true;

  # -- network ---------------------------------------------------------------
  #
  # The network you're on shouldn't learn much. No hostname in DHCP, a random
  # MAC per SSID, rotating v6 addresses, DNS over TLS to someone who isn't the
  # coffee shop. Nothing listens (sshd is off by default); tailscale is the
  # only way in.

  networking.networkmanager = {
    enable = true;
    # nm hands nothing to resolved, so the dhcp resolver never gets a query
    dns = lib.mkForce "none";
    settings.connection = {
      "ipv4.dhcp-send-hostname" = false;
      "ipv6.dhcp-send-hostname" = false;
      "ipv6.ip6-privacy" = 2;
      "wifi.cloned-mac-address" = "stable";
      "ethernet.cloned-mac-address" = "stable";
    };
  };

  # Written as a drop-in rather than through the module's options; it's five
  # lines and I don't want it to move when the module gets refactored again.
  # dot.sb is the fallback because campus wifi blackholes quad9 some days.
  #
  # Captive portal won't load? `sudo resolvectl dns wlan0 <gateway ip>`, log
  # in, `sudo resolvectl revert wlan0`.
  services.resolved.enable = true;
  environment.etc."systemd/resolved.conf.d/dot.conf".text = ''
    [Resolve]
    DNS=9.9.9.9#dns.quad9.net 149.112.112.112#dns.quad9.net
    FallbackDNS=185.222.222.222#dot.sb 45.11.45.11#dot.sb
    DNSOverTLS=yes
    DNSSEC=allow-downgrade
    Domains=~.
    LLMNR=no
    MulticastDNS=no
  '';

  networking.firewall.enable = true;
  networking.firewall.trustedInterfaces = [ "tailscale0" ];
  services.tailscale.enable = true;

  # -- the rest --------------------------------------------------------------

  # prebuilt binaries (pip wheels, release tarballs, appimages) just work
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    stdenv.cc.cc.lib zlib zstd openssl curl libffi xz ncurses icu
  ];

  programs.nix-index-database.comma.enable = true;
  programs.git.enable = true;

  environment.systemPackages = with pkgs; [
    vim curl wget file pciutils usbutils lsof strace
  ];
}
