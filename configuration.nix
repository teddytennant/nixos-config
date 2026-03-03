# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, inputs ? {}, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./nvim.nix
    ];

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Enable experimental features
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Automatic garbage collection
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  # Deduplicate nix store
  nix.optimise = {
    automatic = true;
    dates = [ "weekly" ];
  };

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "gradient"; # Define your hostname.

  # Enable zram swap (compressed RAM-based swap)
  zramSwap = {
    enable = true;
    memoryPercent = 50;
  };

  # Configure network connections interactively with nmcli or nmtui.
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "America/New_York";

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  # i18n.defaultLocale = "en_US.UTF-8";
  # console = {
  #   font = "Lat2-Terminus16";
  #   keyMap = "us";
  #   useXkbConfig = true; # use xkb.options in tty.
  # };

  # Enable the X11 windowing system.
  # services.xserver.enable = true;


  

  # Configure keymap in X11
  # services.xserver.xkb.layout = "us";
  # services.xserver.xkb.options = "eurosign:e,caps:escape";

  # Enable CUPS to print documents.
  # services.printing.enable = true;

  # Enable sound.
  # services.pulseaudio.enable = true;
  # OR
  # services.pipewire = {
  #   enable = true;
  #   pulse.enable = true;
  # };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  # Define a user account. Don't forget to set a password with 'passwd'.
  users.users.gradient = {
    isNormalUser = true;
    uid = 1000;
    extraGroups = [ "wheel" ]; # Enable 'sudo' for the user.
    shell = pkgs.fish; # Set Fish as the default shell for the user
  };

  # Enable passwordless sudo for wheel group
  security.sudo = {
    enable = true;
    wheelNeedsPassword = false;
  };

  # Enable Fish shell
  programs.fish.enable = true;

  # Enable nix-ld for dynamically linked executables
  programs.nix-ld.enable = true;

  # programs.firefox.enable = true;

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    git
    gh
    claude-code
    zoxide
    (pkgs.callPackage ./superfile-latest.nix {})
    nodejs
    rustup
    (python3.withPackages (ps: with ps; [
      pynvim
      jupyter-client
      jupytext
      ipykernel
    ]))
    imagemagick
    fastfetch
    (pkgs.callPackage ./ollama-latest.nix {})
    codex
    openrgb
    cmatrix
    ghostty # Terminfo for Ghostty terminal (needed for SSH from Mac)
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;

  # Enable Tailscale
  services.tailscale.enable = true;
  networking.firewall.trustedInterfaces = [ "tailscale0" ];

  # Enable Syncthing
  services.syncthing = {
    enable = true;
    user = "gradient";
    dataDir = "/home/gradient/ObsidianVault";
    configDir = "/home/gradient/.config/syncthing";
  };

  # Enable Ollama with latest version
  services.ollama = {
    enable = true;
    package = pkgs.callPackage ./ollama-latest.nix {};
    # For GPU acceleration, set package to pkgs.ollama-cuda, pkgs.ollama-rocm, or pkgs.ollama-vulkan
  };

  # Enable OpenRGB
  services.hardware.openrgb.enable = true;

  # Turn off all RGB on boot
  systemd.services.openrgb-off = {
    description = "Turn off all RGB lighting";
    after = [ "openrgb.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStartPre = "/run/current-system/sw/bin/sleep 2";
      ExecStart = "/run/current-system/sw/bin/openrgb --mode static --color 000000";
      User = "gradient";
    };
  };

  # Homepage dashboard
  services.homepage-dashboard = {
    enable = true;
    listenPort = 8082;
    settings = {
      title = "Gradient";
      favicon = "https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/nixos.png";
      theme = "dark";
      color = "slate";
      headerStyle = "clean";
    };
    services = [
      {
        "Services" = [
          {
            "Ollama" = {
              icon = "ollama";
              href = "http://{{HOMEPAGE_VAR_HOST}}:11434";
              description = "Local LLM inference";
              widget = {
                type = "ollama";
                url = "http://localhost:11434";
              };
            };
          }
          {
            "Syncthing" = {
              icon = "syncthing";
              href = "http://{{HOMEPAGE_VAR_HOST}}:8384";
              description = "File synchronisation";
            };
          }
        ];
      }
      {
        "Infrastructure" = [
          {
            "Tailscale" = {
              icon = "tailscale";
              href = "https://login.tailscale.com/admin/machines";
              description = "Mesh VPN";
            };
          }
          {
            "SSH" = {
              icon = "terminal";
              description = "OpenSSH server";
            };
          }
        ];
      }
    ];
    widgets = [
      { resources = { cpu = true; memory = true; disk = "/"; }; }
      {
        search = {
          provider = "duckduckgo";
          target = "_blank";
        };
      }
    ];
  };

  # Firewall — enabled by default, allow Tailscale and Syncthing
  networking.firewall = {
    enable = true;
    allowedTCPPorts = [ 8082 22000 ]; # Homepage dashboard, Syncthing transfer
    allowedUDPPorts = [ 22000 21027 ]; # Syncthing transfer + discovery
  };

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "25.11"; # Did you read the comment?

}
