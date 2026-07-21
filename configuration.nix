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
  # nodejs-20 (EOL) is pulled in transitively by an Electron app; permit it
  nixpkgs.config.permittedInsecurePackages = [
    "nodejs-20.20.2"
    "nodejs-slim-20.20.2"
    "nodejs-20.20.2-source"
  ];

  # whisper-overlay packages (home-manager module's overlay is ignored under
  # useGlobalPkgs, so apply it at the system level here). The upstream
  # realtime-stt Python package doesn't declare `pyproject = true`, which
  # nixpkgs unstable now requires — patch it before pulling in the server.
  nixpkgs.overlays = [
    inputs.whisper-overlay.overlays.default
    inputs.coding-agents.overlays.default
    (final: prev: let
      realtime-stt = final.python3Packages.buildPythonPackage rec {
        pname = "realtime-stt";
        version = "0.1.16";
        pyproject = true;
        src = final.fetchFromGitHub {
          owner = "oddlama";
          repo = "RealtimeSTT";
          rev = "master";
          hash = "sha256-64RE/aT5PxuFFUTvjNefqTlAKWG1fftKV0wcY/hFlcg=";
        };
        build-system = with final.python3Packages; [ setuptools wheel ];
        propagatedBuildInputs = with final.python3Packages; [
          faster-whisper pyaudio scipy torch torchaudio webrtcvad
        ];
        postPatch = ''
          substituteInPlace RealtimeSTT/audio_recorder.py \
            --replace-fail 'import pvporcupine' "" \
            --replace-fail 'import halo' ""
        '';
        preBuild = ''
          cat > setup.py << EOF
          from setuptools import setup
          setup(
            name='realtime-stt',
            packages=['RealtimeSTT'],
            version='${version}',
            install_requires=[
                "PyAudio", "faster-whisper", "webrtcvad",
                "torch", "torchaudio", "scipy",
            ],
          )
          EOF
        '';
        doCheck = false;
      };
    in {
      realtime-stt-server = final.stdenv.mkDerivation {
        pname = "realtime-stt-server";
        version = "0.1.0";
        dontUnpack = true;
        propagatedBuildInputs = [
          (final.python3.withPackages (_: [ realtime-stt ]))
        ];
        installPhase = ''
          install -Dm755 ${inputs.whisper-overlay}/realtime-stt-server.py $out/bin/realtime-stt-server
          # CPU performance: faster-whisper picks fp32 by default on CPU (the
          # ctranslate2 startup warning), which is ~3-4× slower than int8 with
          # similar accuracy. compute_type is shared by main + realtime models
          # in RealtimeSTT, so a single kwarg covers both.
          substituteInPlace $out/bin/realtime-stt-server \
            --replace-fail "'use_microphone': False," "'use_microphone': False, 'compute_type': 'int8',"
        '';
        meta.mainProgram = "realtime-stt-server";
      };

      # Upstream's pinned cargoHash is stale on current nixpkgs; rebuild fresh.
      whisper-overlay = final.rustPlatform.buildRustPackage {
        pname = "whisper-overlay";
        version = "1.0.0";
        src = inputs.whisper-overlay;
        cargoHash = "sha256-jpfVtV5purGQNr/vS2cbSEYdsRTIXx9+oQfS4SPp3EA=";
        nativeBuildInputs = [ final.pkg-config final.wrapGAppsHook4 ];
        buildInputs = with final; [
          gtk4 gtk4-layer-shell wayland pango glib cairo graphene
          gdk-pixbuf harfbuzz vulkan-loader alsa-lib libxkbcommon
        ];
        # Patches:
        #  - Live typing: stream realtime updates into the focused window
        #    (macOS-dictation style), backspacing prior guesses when the
        #    realtime model corrects itself. Patches keyboard.rs to accept
        #    (backspaces, text) tuples and app.rs to compute char-level
        #    diffs against last_typed on every model update.
        #  - 2s flush timeout → 8s (CPU inference can exceed 2s; this is a
        #    safety net — the kind=="result" fix below makes the timer
        #    almost never fire)
        #  - Word { begin } → Word { start } (faster-whisper's Word emits
        #    `start`, not `begin`; upstream client fails to deserialize every
        #    result message, so nothing ever gets typed)
        #  - Inverted shutdown condition: upstream had `kind != "result"`
        #    which never triggers shutdown on the actual final result, so
        #    after release the overlay hangs for the full safety timer.
        #    Flip to `kind == "result"` so a successful flush hides instantly.
        #  - Shrink default window from 1600px wide to 480px and anchor it to
        #    the bottom-right corner so it's a small caption, not a screen-wide bar
        #  - Strip verbose status text ("Connected", "Connecting", …) so only
        #    the nerd-font mic glyph remains; the span color encodes state
        #  - Overwrite style.css with a minimal caption style
        patches = [ ./whisper-live-typing.patch ];
        postPatch = ''
          substituteInPlace src/app.rs \
            --replace-fail "Duration::from_millis(2000)" "Duration::from_millis(8000)" \
            --replace-fail "begin: f32," "start: f32," \
            --replace-fail 'if message.get("kind") != Some(&json!("result")) {' 'if message.get("kind") == Some(&json!("result")) {' \
            --replace-fail ".default_width(1600)" ".default_width(480)" \
            --replace-fail "window.set_anchor(gtk_layer_shell::Edge::Bottom, true);" "window.set_anchor(gtk_layer_shell::Edge::Bottom, true); window.set_anchor(gtk_layer_shell::Edge::Right, true);" \
            --replace-fail "window.set_margin(gtk_layer_shell::Edge::Bottom, 200);" "window.set_margin(gtk_layer_shell::Edge::Bottom, 60); window.set_margin(gtk_layer_shell::Edge::Right, 60);" \
            --replace-fail "</span> Disconnected" "</span>" \
            --replace-fail "</span> Connecting" "</span>" \
            --replace-fail "</span> Waiting for model lock" "</span>" \
            --replace-fail "</span> Connected" "</span>"

          cat > src/style.css <<'CSS'
          window { background-color: transparent; }

          .main-box {
            padding: 8px 14px;
            border-radius: 14px;
            background-color: alpha(#1a1b26, 0.88);
            border: 1px solid alpha(#ffffff, 0.12);
          }

          .live-text {
            font-size: 0.95rem;
            color: #e3e6eb;
            margin: 0;
            padding: 0;
          }

          .connection-status {
            font-family: "JetBrainsMono Nerd Font", monospace;
            font-size: 0.85rem;
            margin: 4px 0 0 0;
            padding: 0;
          }
          CSS
        '';
        meta.mainProgram = "whisper-overlay";
      };
    })
  ];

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
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;
  # Show the boot menu for 5 s so the Zen specialisation is one arrow-key away.
  boot.loader.timeout = 5;

  # Default: cachyos LTS (6.12) via chaotic-nyx — stable LTS base + BORE/cachy
  # scheduler tuning. Switched from bleeding-edge cachyos (6.18), which had an
  # amdgpu VPE queue-reset regression on the Radeon 860M ("VPE queue reset
  # failed") that wedged the GPU scheduler and froze GPU apps (ghostty/brave).
  # Latest cachyos, mainline, and zen remain specialisations for fallback at the
  # systemd-boot menu.
  boot.kernelPackages = pkgs.linuxPackages_cachyos-lts;

  specialisation.cachyos-latest.configuration = {
    system.nixos.tags = [ "cachyos-latest" ];
    boot.kernelPackages = lib.mkForce pkgs.linuxPackages_cachyos;
  };

  specialisation.mainline-kernel.configuration = {
    system.nixos.tags = [ "mainline-kernel" ];
    boot.kernelPackages = lib.mkForce pkgs.linuxPackages;
  };

  specialisation.zen-kernel.configuration = {
    system.nixos.tags = [ "zen-kernel" ];
    boot.kernelPackages = lib.mkForce pkgs.linuxPackages_zen;
  };

  # AMD CPU microcode updates (correctness + occasional perf, zero runtime cost).
  hardware.cpu.amd.updateMicrocode = true;

  # systemd-based initrd: faster boot, better service ordering, zero runtime cost.
  boot.initrd.systemd.enable = true;

  # LUKS auto-unlock via TPM2 (PCR 7). Keyslot 3 holds the TPM2-sealed key;
  # the recovery passphrase in slot 2 is the only fallback if PCR state changes.
  boot.initrd.luks.devices."cryptroot".crypttabExtraOpts = [ "tpm2-device=auto" ];

  networking.hostName = "nixos"; # Define your hostname.

  # Enable zram swap (compressed RAM-based swap)
  zramSwap = {
    enable = true;
    memoryPercent = 50;
  };

  # earlyoom: kill the biggest runaway process BEFORE the box thrashes itself
  # into an unrecoverable freeze. On a 14 GB laptop with zram swap, the kernel
  # OOM killer fires too late under heavy thrash — a 2026-06-13 crash exhausted
  # RAM + all 7 GB of zram and hard-froze (needed a power reset) without ever
  # cleanly OOM-killing anything. earlyoom acts at a free-memory threshold so
  # userspace dies, not the whole machine.
  services.earlyoom = {
    enable = true;
    freeMemThreshold = 5;    # act when available RAM drops below 5%
    freeSwapThreshold = 10;  # ...and zram swap below 10% (fire before deep thrash)
    enableNotifications = true;
    extraArgs = [
      "-g"                   # kill the whole process group (e.g. a runaway build)
      # Prefer to sacrifice memory hogs we can relaunch over the desktop session.
      "--avoid" "^(Hyprland|sway|waybar|systemd|sshd|cryptsetup)$"
      "--prefer" "^(\\.llama-cpp-wrapped|llama-server|ollama|chrome|brave|electron|node|python3?)$"
    ];
  };

  # SSD TRIM for NVMe longevity
  services.fstrim.enable = true;

  # ext4 noatime: skip access-time writes on every read (SSD wear + tiny perf win).
  # hardware-configuration.nix declares `/` with no options, so this merges cleanly.
  fileSystems."/".options = [ "noatime" ];

  # Wipe /tmp on boot — keeps cruft from accumulating across reboots.
  boot.tmp.cleanOnBoot = true;

  # fwupd: pull firmware updates from LVFS (EC, battery, fingerprint reader,
  # Thunderbolt, BIOS). Service is socket-activated; only runs when invoked
  # via `fwupdmgr refresh && fwupdmgr update`.
  services.fwupd.enable = true;

  # Power profile switching: TLP replaces power-profiles-daemon (mutually
  # exclusive — TLP module asserts if PPD is enabled). TLP gives finer-grained
  # AC/battery splits than powerprofilesctl's three-mode dial.
  services.power-profiles-daemon.enable = false;

  services.tlp = {
    enable = true;
    settings = {
      # CPU (amd-pstate-epp): governor + EPP hint + turbo boost
      CPU_SCALING_GOVERNOR_ON_AC  = "performance";
      CPU_SCALING_GOVERNOR_ON_BAT = "powersave";
      CPU_ENERGY_PERF_POLICY_ON_AC  = "performance";
      CPU_ENERGY_PERF_POLICY_ON_BAT = "power";
      CPU_BOOST_ON_AC  = 1;
      CPU_BOOST_ON_BAT = 0;

      # Firmware-level platform profile (also reflected in /sys/.../platform_profile)
      PLATFORM_PROFILE_ON_AC  = "performance";
      PLATFORM_PROFILE_ON_BAT = "low-power";

      # Runtime PM (sound power save set further below — kept off to silence
      # HDA codec wake-pop "grasshopper" clicks)
      RUNTIME_PM_ON_AC  = "auto";
      RUNTIME_PM_ON_BAT = "auto";

      # NVMe/disk: allow firmware power states; TLP also tunes IO scheduler
      DISK_APM_LEVEL_ON_AC  = "254 254";
      DISK_APM_LEVEL_ON_BAT = "128 128";

      # AMD panel adaptive backlight: max savings on battery (slight color shift)
      AMDGPU_ABM_LEVEL_ON_AC  = 0;
      AMDGPU_ABM_LEVEL_ON_BAT = 3;

      # Audio codec power-save off: HDA wake-from-sleep clicks ("grasshopper"
      # popping from speakers). Costs ~0.3 W idle but the alternative is audible.
      SOUND_POWER_SAVE_ON_AC  = 0;
      SOUND_POWER_SAVE_ON_BAT = 0;

      # PCIe ASPM: TLP's default is "default", which overrides the kernel param
      # (pcie_aspm.policy=powersupersave) on every TLP start. Pin it explicitly.
      PCIE_ASPM_ON_AC  = "powersupersave";
      PCIE_ASPM_ON_BAT = "powersupersave";

      # WiFi PSM + GPU DPM to the existing udev rules, and BAT0 charge thresholds
      # to systemd.services.battery-charge-threshold.
    };
  };

  # Battery charge threshold — cap at 80% by default for longevity. The
  # charge-toggle script flips between 80% and 100% and writes the desired stop
  # value to /var/lib/charge-threshold, which this service restores on boot.
  systemd.services.battery-charge-threshold = {
    description = "Restore battery charge threshold from /var/lib/charge-threshold";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-udev-settled.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      stop=80
      [ -r /var/lib/charge-threshold ] && stop=$(cat /var/lib/charge-threshold)
      start=$(( stop > 5 ? stop - 5 : stop ))
      echo "$start" > /sys/class/power_supply/BAT0/charge_control_start_threshold
      echo "$stop"  > /sys/class/power_supply/BAT0/charge_control_end_threshold
    '';
  };

  # Short-tap power button = lock screen. Long-press still powers off as a fail-safe.
  services.logind.powerKey = "lock";
  services.logind.powerKeyLongPress = "poweroff";

  # ── Battery/power tuning ───────────────────────────────────────
  # Kernel params: aggressive PCIe ASPM (per-device L1 substates) + NVMe APST
  # (allow deeper NVMe sleep states by raising the allowed transition latency).
  boot.kernelParams = [
    "pcie_aspm.policy=powersupersave"
    # Module param is nvme_core (underscore). The old "nvme.core." spelling was
    # silently ignored, leaving the default 100000us — which permits PS4 (50ms
    # exit latency). 6000 caps the drive at PS3.
    "nvme_core.default_ps_max_latency_us=6000"
    "nmi_watchdog=0"
    # Note: P14s Gen 6 firmware only advertises s2idle — no S3 deep sleep.
    # `mem_sleep_default=deep` is rejected by the kernel here.

    # Performance: disable CPU vulnerability mitigations (Spectre/Meltdown/etc.)
    # for ~5–30% speedup depending on workload. Trade-off: weaker isolation if
    # untrusted code runs locally — acceptable on a personal laptop.
    "mitigations=off"
    # Promote PREEMPT_DYNAMIC default → full preemption for desktop responsiveness
    # (lower scheduling latency, smoother under load).
    "preempt=full"

    # AMD GPU stability workarounds for repeated MES scheduler lockups
    # ("MES ring buffer is full" + fence timeouts + hard hangs) on the
    # Radeon 860M / Krackan iGPU (Strix Point / Ryzen AI 300 series).
    # Observed under Hyprland with various workloads; the firmware MES
    # stops responding and the driver cannot recover.
    # These three parameters are the most commonly reported effective
    # mitigations in the community (Framework 13 AI 300 + similar reports).
    "amdgpu.mes=0"             # Disable Micro Engine Scheduler (primary fix)
    "amdgpu.dcdebugmask=0x10"  # Disable PSR (helped related display/GPU hangs)
    "amdgpu.cwsr_enable=0"     # Disable compute wave store/resume (MES-related)

    # Disable the VPE (Video Processing Engine) IP block entirely. VPE is block
    # 11 on this iGPU; its queue-reset path is buggy ("VPE queue reset failed"
    # 2026-06-17), wedging the GPU scheduler and freezing GPU apps. ip_block_mask
    # defaults to 0xffffffff; clearing bit 11 (-> 0xfffff7ff) drops only VPE.
    # VPE is just video post-processing offload — VCN hardware decode (block 8),
    # display (block 5), and gfx (block 6) are untouched.
    "amdgpu.ip_block_mask=0xfffff7ff"

    # Disable zswap: redundant on a zram-only swap setup. zswap is a compressed
    # RAM cache meant to sit in FRONT of a real (disk) swap device — but here the
    # only swap is zram, which already compresses in RAM. Stacking the two means
    # double-compression and wasted RAM. A 2026-06-13 hard freeze had
    # zswap_shrinker_scan right in the kswapd page-allocation-failure stack.
    "zswap.enabled=0"
  ];

  # Run `powertop --auto-tune` at boot: applies conservative USB/audio/SATA
  # autosuspend defaults. One-shot, safe on modern hardware.
  powerManagement.powertop.enable = true;

  # Dynamic AC/battery tuning via udev. Toggles GPU DPM and WiFi PSM on
  # charger plug/unplug. `AC` is the AC adapter device on this ThinkPad.
  services.udev.extraRules = ''
    # AMD GPU DPM: low on battery, auto on AC (matches card1, the only dGPU/iGPU)
    SUBSYSTEM=="power_supply", KERNEL=="AC", ATTR{online}=="0", RUN+="${pkgs.runtimeShell} -c 'echo low > /sys/class/drm/card1/device/power_dpm_force_performance_level'"
    SUBSYSTEM=="power_supply", KERNEL=="AC", ATTR{online}=="1", RUN+="${pkgs.runtimeShell} -c 'echo auto > /sys/class/drm/card1/device/power_dpm_force_performance_level'"
    # WiFi MT7925: power save on battery, off on AC (mac80211 runtime toggle)
    SUBSYSTEM=="power_supply", KERNEL=="AC", ATTR{online}=="0", RUN+="${pkgs.iw}/bin/iw dev wlan0 set power_save on"
    SUBSYSTEM=="power_supply", KERNEL=="AC", ATTR{online}=="1", RUN+="${pkgs.iw}/bin/iw dev wlan0 set power_save off"
    # Syncthing: always running on AC, stopped on battery. Combined with
    # ConditionACPower on the unit, boots on battery stay clean.
    SUBSYSTEM=="power_supply", KERNEL=="AC", ATTR{online}=="1", RUN+="${pkgs.systemd}/bin/systemctl --no-block start syncthing"
    SUBSYSTEM=="power_supply", KERNEL=="AC", ATTR{online}=="0", RUN+="${pkgs.systemd}/bin/systemctl --no-block stop syncthing"
    # ryzenadj: re-apply TDP cap on every AC state change (oneshot service handles AC vs BAT)
    SUBSYSTEM=="power_supply", KERNEL=="AC", RUN+="${pkgs.systemd}/bin/systemctl --no-block restart ryzen-power-cap"

    # USB HID keyboards: never autosuspend. powertop --auto-tune sets
    # 2000 ms which makes external keyboards (e.g. SteelSeries Apex Pro Gen 3)
    # flicker on/off as they re-wake on every keystroke.
    SUBSYSTEM=="usb", ATTR{bInterfaceClass}=="03", ATTR{bInterfaceSubClass}=="01", ATTR{bInterfaceProtocol}=="01", TEST=="power/control", ATTR{power/control}="on"
    # Belt-and-suspenders: also pin SteelSeries by vendor (covers non-boot-protocol interfaces)
    SUBSYSTEM=="usb", ATTRS{idVendor}=="1038", TEST=="power/control", ATTR{power/control}="on"

    # Force bluetooth rfkill clear on every device add/change. systemd-rfkill
    # restores saved state (often soft=1 from a Fn-key or suspend glitch),
    # which then requires sudo to undo. Keeping rfkill clear lets bluetui /
    # bluetoothctl power the adapter on over D-Bus without privilege; combined
    # with hardware.bluetooth.powerOnBoot the adapter comes up powered at boot.
    SUBSYSTEM=="rfkill", ENV{RFKILL_TYPE}=="bluetooth", ACTION=="add|change", ATTR{soft}="0"

    # keyd's virtual pointer declares absolute axes (ABS_X/ABS_Y), so udev tags
    # it ID_INPUT_JOYSTICK and SDL games (CS2) read it as a dead-centered gamepad
    # stick — every frame the game yanks aim back to center on ANY input device
    # (real mouse, TrackPoint). Strip the joystick tag so SDL ignores it.
    SUBSYSTEM=="input", ATTRS{name}=="keyd virtual pointer", ENV{ID_INPUT_JOYSTICK}="0"

    # F4 mic activity LED: detach kernel `audio-micmute` trigger and make brightness
    # world-writable so the user-level mic-led service can control it directly
    # (LED on only while a mic is actively being captured from).
    SUBSYSTEM=="leds", KERNEL=="platform::micmute", ACTION=="add|change", ATTR{trigger}="none", RUN+="${pkgs.coreutils}/bin/chmod 666 /sys/class/leds/platform::micmute/brightness"

    # uinput device for user-space input emulation (virtual keyboards, game overlays, etc.).
    KERNEL=="uinput", MODE="0660", GROUP="uinput"
  '';

  # Apply the battery/AC profile at boot: udev only fires on state *changes*,
  # so booting on battery leaves GPU DPM "auto" and WiFi PSM off until you
  # unplug/replug. This oneshot seeds the correct initial state.
  #
  # iwd brings wlan0 up *after* this used to fire — `iw set power_save` would
  # bail with `No such device (-19)`. We now wait for iwd and retry the iw call
  # for up to 10 s so the PSM toggle actually lands.
  systemd.services.power-tuning-boot = {
    description = "Apply AC/battery power profile at boot";
    wantedBy = [ "multi-user.target" ];
    # Run AFTER powertop.service — powertop --auto-tune sets cpufreq/boost=0
    # and DPM=auto, clobbering whatever this service wrote earlier.
    after = [ "systemd-udev-settle.service" "iwd.service" "powertop.service" ];
    wants = [ "iwd.service" ];
    serviceConfig.Type = "oneshot";
    script = ''
      # Re-enable CPU boost (powertop disables it). EPP/governor/ryzenadj
      # already shape the boost envelope; the global flag should stay on so
      # bursty work can race to idle.
      echo 1 > /sys/devices/system/cpu/cpufreq/boost
      on=$(cat /sys/class/power_supply/AC/online 2>/dev/null || echo 0)
      if [ "$on" = "1" ]; then
        echo auto > /sys/class/drm/card1/device/power_dpm_force_performance_level
        psm=off
      else
        echo low  > /sys/class/drm/card1/device/power_dpm_force_performance_level
        psm=on
      fi
      # Retry iw until wlan0 exists (up to ~10 s)
      for i in $(seq 1 10); do
        if ${pkgs.iw}/bin/iw dev wlan0 set power_save "$psm" 2>/dev/null; then
          exit 0
        fi
        sleep 1
      done
      echo "wlan0 never appeared; skipping PSM toggle" >&2
    '';
  };

  # Ryzen TDP cap: leaves AC unconstrained (firmware decides — chip can boost
  # freely up to its rated 54 W cTDP), but caps battery to 18 W STAPM with 25 W
  # short bursts. Keeps battery snappy for foreground work without letting
  # background load drain it. Tune values via `ryzenadj -i` to read current state.
  systemd.services.ryzen-power-cap = {
    description = "Apply Ryzen TDP cap based on AC/battery state";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-udev-settle.service" ];
    serviceConfig.Type = "oneshot";
    script = ''
      on=$(cat /sys/class/power_supply/AC/online 2>/dev/null || echo 0)
      if [ "$on" = "1" ]; then
        # AC: aggressive — sustained 45 W, short boost 65 W, thermal limit 95 °C.
        ${pkgs.ryzenadj}/bin/ryzenadj \
          --stapm-limit=45000 --fast-limit=65000 --slow-limit=45000 \
          --tctl-temp=95 || true
      else
        # Battery: conservative — sustained 18 W, short boost 25 W, cooler 85 °C.
        ${pkgs.ryzenadj}/bin/ryzenadj \
          --stapm-limit=18000 --fast-limit=25000 --slow-limit=18000 \
          --tctl-temp=85 || true
      fi
    '';
  };

  # ── Fan control (thinkfan) ─────────────────────────────────────
  # thinkpad_acpi exposes /proc/acpi/ibm/fan only when fan_control=1. Set it
  # explicitly so it survives kernel/firmware bumps (some builds default 0).
  boot.extraModprobeConfig = "options thinkpad_acpi fan_control=1";

  # Two profiles, picked at thinkfan startup by reading /var/lib/thinkfan-mode.
  # The `thinkfan-mode` script (in systemPackages) writes that file and restarts
  # the service. Default = balanced (quiet, fan off below ~60 °C).
  environment.etc."thinkfan.conf".text = ''
    # Balanced: fan kicks on at ~50 °C (low/quiet), ramps gently. k10temp Tctl
    # is primary; amdgpu edge as secondary. Two-column levels mean: enter level
    # when ANY sensor crosses `low`, leave when ALL sensors fall below `low` of next.
    sensors:
      - hwmon: /sys/class/hwmon
        name: k10temp
        indices: [1]
      - hwmon: /sys/class/hwmon
        name: amdgpu
        indices: [1]

    fans:
      - tpacpi: /proc/acpi/ibm/fan

    levels:
      - [0, 0,  50]
      - [1, 45, 62]
      - [2, 58, 72]
      - [3, 68, 78]
      - [4, 74, 84]
      - [5, 80, 90]
      - [7, 87, 32767]
  '';

  environment.etc."thinkfan-performance.conf".text = ''
    # Performance: fan engages at 45 °C, climbs aggressively. Same sensors.
    sensors:
      - hwmon: /sys/class/hwmon
        name: k10temp
        indices: [1]
      - hwmon: /sys/class/hwmon
        name: amdgpu
        indices: [1]

    fans:
      - tpacpi: /proc/acpi/ibm/fan

    levels:
      - [0, 0,  45]
      - [1, 40, 55]
      - [2, 50, 62]
      - [3, 58, 68]
      - [4, 64, 74]
      - [5, 70, 80]
      - [7, 76, 32767]
  '';

  # Custom thinkfan unit (not services.thinkfan — that module owns
  # /etc/thinkfan.conf and would fight the mode switcher). Reads persisted
  # mode from /var/lib/thinkfan-mode, links /run/thinkfan.conf accordingly.
  systemd.services.thinkfan = {
    description = "thinkfan ThinkPad fan control";
    wantedBy = [ "multi-user.target" ];
    after    = [ "basic.target" ];
    preStart = ''
      mode=balanced
      [ -r /var/lib/thinkfan-mode ] && mode=$(cat /var/lib/thinkfan-mode)
      case "$mode" in
        performance) ln -sfn /etc/thinkfan-performance.conf /run/thinkfan.conf ;;
        *)           ln -sfn /etc/thinkfan.conf             /run/thinkfan.conf ;;
      esac
    '';
    serviceConfig = {
      Type      = "simple";
      ExecStart = "${pkgs.thinkfan}/bin/thinkfan -n -c /run/thinkfan.conf";
      Restart   = "on-failure";
      RestartSec = "5s";
    };
  };

  # MediaTek MT7925 Wi-Fi fails to suspend on this box (mt7925e returns -110 /
  # ETIMEDOUT during pci_pm_suspend), which trips "Some devices failed to
  # suspend, or early wake event detected" and immediately resumes the machine.
  # Work around the driver bug by unloading the module before sleep and
  # reloading it on resume. ExecStart runs when the unit starts (entering
  # sleep.target); ExecStop runs when it stops (on resume).
  # Bound to the suspend *services* (not sleep.target) with Before+WantedBy so
  # the unload runs immediately before each freeze. Must NOT use
  # RemainAfterExit: a remain-after-exit oneshot only runs ExecStart once per
  # boot, so after the first suspend the (resume-reloaded) module is never
  # unloaded again and every later suspend aborts with -110.
  systemd.services.mt7925-suspend-fix = {
    description = "Unload mt7925e before sleep (fails to suspend, aborts suspend)";
    before = [ "systemd-suspend.service" "systemd-hibernate.service" "systemd-hybrid-sleep.service" "systemd-suspend-then-hibernate.service" ];
    wantedBy = [ "systemd-suspend.service" "systemd-hibernate.service" "systemd-hybrid-sleep.service" "systemd-suspend-then-hibernate.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "-${pkgs.kmod}/bin/modprobe -r mt7925e";
    };
  };

  # Reload mt7925e on resume. Bound to suspend.target (ordered After) so it
  # fires promptly when leaving sleep, instead of riding on the previous
  # unit's ExecStop, which was hostage to sleep.target teardown ordering and
  # lagged ~4 min on this box (Wi-Fi dead the whole window before reload).
  systemd.services.mt7925-resume-fix = {
    description = "Reload mt7925e after resume";
    after = [ "suspend.target" "hibernate.target" "hybrid-sleep.target" "suspend-then-hibernate.target" ];
    wantedBy = [ "suspend.target" "hibernate.target" "hybrid-sleep.target" "suspend-then-hibernate.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "-${pkgs.kmod}/bin/modprobe mt7925e";
    };
  };

  # gvfs: trash:// backend for Nautilus, mounting, etc.
  services.gvfs.enable = true;

  # usbmuxd: USB multiplexing for iOS devices (required by xtool / libimobiledevice)
  services.usbmuxd.enable = true;

  # gnome-keyring: provides org.freedesktop.secrets (libsecret backend)
  # Needed by GNOME Authenticator and anything else using the Secret Service API.
  services.gnome.gnome-keyring.enable = true;

  # envfs: FUSE filesystem that makes /bin and /usr/bin resolve any binary on
  # the system PATH (e.g. /bin/bash, /usr/bin/env). Prebuilt binaries that
  # hardcode FHS shell paths — Grok Build's run_command tool execve's
  # /bin/bash — fail with ENOENT on stock NixOS, which only ships /bin/sh.
  services.envfs.enable = true;

  # locate: plocate backend with a periodic updatedb (provides the `locate`
  # command and a daily-ish index of the filesystem).
  services.locate = {
    enable = true;
    package = pkgs.plocate;
  };

  # TCP BBR + cake qdisc — better latency under load than cubic+fq_codel.
  boot.kernelModules = [ "tcp_bbr" "uinput" ];

  # Kernel tuning — desktop responsiveness + network throughput.
  boot.kernel.sysctl = {
    # zram-aware swappiness: prefer compressed RAM over disk
    "vm.swappiness" = 180;
    # zram compresses per-page; reading multiple pages per swap-in wastes
    # decompression work. 0 = single-page swap-ins, the right setting for zram.
    "vm.page-cluster" = 0;

    # Memory: bound dirty bytes (snappier writes than ratio-based on big RAM)
    "vm.dirty_bytes" = 33554432;             # 32 MiB
    "vm.dirty_background_bytes" = 16777216;  # 16 MiB
    "vm.dirty_writeback_centisecs" = 1500;   # 15s
    "vm.vfs_cache_pressure" = 50;            # keep dentry/inode cache hotter
    "vm.max_map_count" = 2147483642;         # required by some games (Hogwarts, Star Citizen)

    # Scheduler: snappier desktop, no split-lock penalty for games/legacy code
    "kernel.split_lock_mitigate" = 0;
    "kernel.sched_cfs_bandwidth_slice_us" = 3000;

    # Network: BBR + cake, larger buffers, fast open, more backlog
    "net.core.default_qdisc" = "cake";
    "net.ipv4.tcp_congestion_control" = "bbr";
    "net.ipv4.tcp_fastopen" = 3;
    "net.core.netdev_max_backlog" = 16384;
    "net.core.rmem_max" = 16777216;
    "net.core.wmem_max" = 16777216;
    "net.ipv4.tcp_rmem" = "4096 87380 16777216";
    "net.ipv4.tcp_wmem" = "4096 65536 16777216";
  };

  # Configure network connections interactively with nmcli or nmtui.
  networking.networkmanager.enable = true;
  # Use wpa_supplicant (NM's default backend). The iwd backend kept its own
  # network store and autoconnected independently, so NM only ever saw
  # disposable nm-generated/external profiles in /run (wiped on reboot) — which
  # is why saved networks kept "disappearing". wpa_supplicant lets NM fully own
  # connections and persist them to /etc/NetworkManager/system-connections.
  networking.networkmanager.wifi.backend = "wpa_supplicant";

  # Don't broadcast hostname via DHCP, prefer temporary IPv6 addresses
  # (RFC 4941 privacy extensions — rotates IPv6 SLAAC suffix periodically).
  # wifi.cloned-mac-address=stable gives a per-SSID stable random MAC (each
  # network sees a consistent fake MAC, networks can't correlate across each
  # other or our real MAC) — the equivalent of iwd's AddressRandomization=network.
  networking.networkmanager.settings = {
    connection = {
      "ipv4.dhcp-send-hostname" = false;
      "ipv6.dhcp-send-hostname" = false;
      "ipv6.ip6-privacy" = 2;
      "wifi.cloned-mac-address" = "stable";
    };
    # Connectivity checking: lets NM detect captive portals (hotel/airport
    # "log in on a website" networks). When state flips to "portal", nm-applet
    # pops a "Log in" notification that opens the portal in the browser.
    connectivity = {
      uri = "http://nmcheck.gnome.org/check_network_status.txt";
      interval = 300;
    };
  };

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

  # AMD Radeon 860M (RDNA 3.5) — VA-API via mesa radeonsi, Vulkan via RADV
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      rocmPackages.clr.icd        # OpenCL ICD (rocm-opencl)
    ];
  };
  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = "radeonsi";
    # Mesa/RADV perf knobs: graphics pipeline library (faster shader compile),
    # smart access memory (resizable BAR), bigger persistent shader cache.
    RADV_PERFTEST = "gpl,sam";
    MESA_SHADER_CACHE_MAX_SIZE = "4G";
    # Force native Wayland for Electron/Chromium apps (avoids XWayland round-trip)
    NIXOS_OZONE_WL = "1";

    # Audio plugin paths for Carla, Reaper, etc. (LV2/VST3/CLAP)
    LV2_PATH = "/run/current-system/sw/lib/lv2:/etc/profiles/per-user/nixos/.lv2:/home/nixos/.lv2";
    VST3_PATH = "/run/current-system/sw/lib/vst3:/etc/profiles/per-user/nixos/.vst3:/home/nixos/.vst3";
    CLAP_PATH = "/run/current-system/sw/lib/clap:/etc/profiles/per-user/nixos/.clap:/home/nixos/.clap";
  };


  # Hyprland Wayland compositor (launched via UWSM for proper systemd/dbus integration)
  programs.hyprland.enable = true;
  programs.hyprland.withUWSM = true;
  programs.uwsm.enable = true;

  # Sway as a second session. Config at ~/.config/sway/config; pick the
  # session with F3 in tuigreet.
  programs.sway = {
    enable = true;
    wrapperFeatures.gtk = true;
    # autotiling = Hyprland-dwindle-style alternating splits;
    # swaysome = Hyprland-style per-monitor workspace groups
    extraPackages = with pkgs; [ swaylock swayidle autotiling swaysome ];
  };
  # swaylock needs a PAM service or pam_authenticate() rejects every password
  security.pam.services.swaylock = { };

  # greetd login manager with tuigreet. --sessions exposes all installed
  # wayland sessions (F3 menu); --cmd stays as the Hyprland default and
  # --remember-session brings back whatever was picked last.
  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --remember-session --sessions ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions --cmd 'uwsm start -- hyprland-uwsm.desktop'";
        user = "greeter";
      };
    };
  };

  # Auto-unlock gnome-keyring when logging in via greetd (uses login password).
  # fprintAuth = false removes pam_fprintd from tuigreet's PAM stack —
  # tuigreet runs PAM serially (unlike hyprlock's parallel auth), so with
  # pam_fprintd present the greeter blocks on a fingerprint scan and never
  # accepts the typed password. Boot login = password only; hyprlock keeps
  # both password and fingerprint in parallel.
  security.pam.services.greetd = {
    enableGnomeKeyring = true;
    fprintAuth = false;
  };

  # hyprlock needs its own PAM service to accept typed passwords. Without this
  # file in /etc/pam.d, pam_authenticate() fails immediately and only the
  # fingerprint D-Bus path works. fprintAuth = false keeps pam_fprintd out of
  # this stack so the password prompt isn't blocked waiting for a scan —
  # hyprlock's own `auth { fingerprint:enabled }` already drives fprintd
  # directly over D-Bus in parallel.
  security.pam.services.hyprlock = {
    fprintAuth = false;
  };

  # Fingerprint reader (Synaptics 06cb:00f9). Enroll with `fprintd-enroll`.
  # hyprlock talks to fprintd directly via D-Bus (see its `auth` block), so
  # fprintd is intentionally NOT wired into PAM — pam_fprintd in the chain
  # blocks the password module and only fingerprint would work.
  services.fprintd.enable = true;

  # Bluetooth. powerOnBoot=true so the adapter is on at every login.
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings = {
      General = {
        JustWorksRepairing = "always";
      };
    };
  };
  services.blueman.enable = true;
  # nixpkgs blueman module bug: its drop-in adds a second ExecStart on top of
  # the packaged unit without resetting it, so systemd refuses the unit
  # ("more than one ExecStart"). Reset ExecStart explicitly.
  systemd.user.services.blueman-applet.serviceConfig.ExecStart = lib.mkForce [
    ""
    "${pkgs.blueman}/bin/blueman-applet"
  ];

  # OpenRGB — drive color of attached RGB peripherals (keyboards, mice, etc.)
  # from theme-switch. Enabling the service installs the udev rules so the
  # CLI can talk to hidraw devices without root, and starts a lightweight
  # server so one-shot `openrgb -c COLOR -m static` calls apply instantly.
  services.hardware.openrgb = {
    enable = true;
    motherboard = "amd";
  };
  # Bind OpenRGB SDK server to loopback only (default is 0.0.0.0 = LAN-listening).
  systemd.services.openrgb.serviceConfig.ExecStart = lib.mkForce
    "${pkgs.openrgb}/bin/openrgb --server --server-host 127.0.0.1 --server-port ${toString config.services.hardware.openrgb.server.port}";

  # Don't auto-start the SDK server — theme-switch invokes the openrgb CLI
  # one-shot, which talks to hidraw directly via the udev rules. Saves a
  # persistent process. Start manually with `systemctl start openrgb` if needed.
  systemd.services.openrgb.wantedBy = lib.mkForce [ ];

  # Early KMS for amdgpu (proper resolution from boot splash onward)
  boot.initrd.kernelModules = [ "amdgpu" ];


  # CUPS printing — socket-activated so the daemon only runs when a client
  # actually talks to it (saves an always-on service).
  services.printing = {
    enable = true;
    startWhenNeeded = true;
    drivers = [ pkgs.gutenprint pkgs.gutenprintBin ];
  };
  # cups-browsed enabled so network/IPP printers auto-appear in CUPS (and
  # therefore in Brave's print dialog).
  systemd.services.cups-browsed.enable = true;
  # Avahi/mDNS enabled so DNS-SD printer discovery (Bonjour/AirPrint) works.
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };

  # keyd: remap KEY_RIGHTMETA → KEY_F23 system-wide so the Apex Pro right Win key
  # also triggers whisper-overlay (which is bound to KEY_F23, the Copilot key on
  # the laptop). The built-in keyboard has no right Meta, so this is harmless there.
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings.main.rightmeta = "f23";
    };
  };

  # PipeWire audio (low-latency + JACK)
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
    extraConfig.pipewire = {
      "92-low-latency" = {
        "context.properties" = {
          "default.clock.rate" = 48000;
          "default.clock.quantum" = 128;
          "default.clock.min-quantum" = 64;
          "default.clock.max-quantum" = 1024;
        };
      };
    };
    extraConfig.pipewire-pulse = {
      "92-low-latency" = {
        "pulse.properties" = {
          "pulse.min.req" = "128/48000";
          "pulse.default.req" = "128/48000";
          "pulse.max.req" = "128/48000";
          "pulse.min.quantum" = "128/48000";
          "pulse.max.quantum" = "128/48000";
        };
        "stream.properties" = {
          "node.latency" = "128/48000";
        };
      };
    };
    wireplumber.extraConfig = {
      "50-bluez" = {
        "monitor.bluez.properties" = {
          "bluez5.enable-sbc-xq" = true;
          "bluez5.enable-msbc" = true;
          "bluez5.enable-hw-volume" = true;
          "bluez5.roles" = [ "a2dp_sink" "a2dp_source" "bap_sink" "bap_source" "hsp_hs" "hsp_ag" "hfp_hf" "hfp_ag" ];
          # Keep headphones in A2DP (hi-fi stereo) always. Apps like Counter-Strike
          # open the mic, which otherwise auto-switches BT to HSP (mono 16kHz).
          # Trade-off: BT headset mic won't work — use laptop mic for voice chat.
          "bluez5.autoswitch-profile" = false;
          # AirPods (LibrePods) tap-gesture media controls: BlueZ needs an AVRCP
          # target advertised so the buds will send play/pause/skip AVRCP events.
          "bluez5.dummy-avrcp-player" = true;
        };
        # No media-source-role = "input" override — that biases wireplumber
        # toward HSP on connect, which defeats the autoswitch-profile = false
        # setting above. Let the card default to A2DP.
        "monitor.bluez.rules" = [ ];
      };
      "50-alsa-midi" = {
        "monitor.alsa.rules" = [
          {
            matches = [
              { "node.name" = "~alsa_input.*"; }
              { "node.name" = "~alsa_output.*"; }
            ];
            actions = {
              update-props = {
                "api.alsa.period-size" = 128;
                "api.alsa.headroom" = 64;
              };
            };
          }
        ];
        "monitor.alsa.midi.rules" = [
          {
            matches = [{ "device.name" = "~alsa_card.*"; }];
            actions = {
              update-props = {
                "api.alsa.use-acp" = true;
              };
            };
          }
        ];
      };
    };
  };

  # Real-time scheduling for audio
  security.rtkit.enable = true;
  security.pam.loginLimits = [
    { domain = "@audio"; item = "memlock"; type = "-"; value = "unlimited"; }
    { domain = "@audio"; item = "rtprio"; type = "-"; value = "99"; }
    { domain = "@audio"; item = "nice"; type = "-"; value = "-19"; }
  ];

  # XDG portal for Wayland (screen sharing, file dialogs, etc.)
  xdg.portal = {
    enable = true;
    extraPortals = [
      pkgs.xdg-desktop-portal-hyprland
      pkgs.xdg-desktop-portal-gtk
      pkgs.xdg-desktop-portal-termfilechooser
    ];
    config.common = {
      default = [ "hyprland" "gtk" ];
      # Open dialogs use GTK; only Save dialogs route to yazi via termfilechooser.
      "org.freedesktop.impl.portal.FileChooser.SaveFile" = [ "termfilechooser" ];
      "org.freedesktop.impl.portal.FileChooser.SaveFiles" = [ "termfilechooser" ];
    };
  };

  # Fonts
  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    nerd-fonts.iosevka
    (callPackage ./ioskeley-mono.nix {}) # free Berkeley Mono lookalike (Iosevka build)
    noto-fonts
    noto-fonts-color-emoji
  ];

  # Define a user account. Don't forget to set a password with 'passwd'.
  users.users.nixos = {
    isNormalUser = true;
    uid = 1000;
    extraGroups = [ "wheel" "networkmanager" "docker" "audio" "render" "video" "libvirtd" "kvm" "input" "uinput" "usbmux" ]; # render/video for ROCm; libvirtd/kvm for VMs; input for evdev (whisper-overlay); uinput for virtual input devices; usbmux for iOS via xtool
    shell = pkgs.bash; # Bash is the default login shell (fish still installed/usable)
  };

  # Enable passwordless sudo for wheel group
  security.sudo = {
    enable = true;
    wheelNeedsPassword = false;
  };

  # Enable Fish shell
  programs.fish.enable = true;

  # Enable nix-ld for dynamically linked executables (jaxlib, ML wheels, etc.)
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    stdenv.cc.cc.lib
    zlib
    # Swift toolchain (official Ubuntu tarball under ~/.local/opt/swift) needs these
    ncurses
    libxml2
    curl
    sqlite
    xz
    icu
    libffi
    libedit
    openssl
    zstd
    util-linux
  ];

  # nh — nicer wrapper for nixos-rebuild (nh os switch, nh os boot, etc.)
  programs.nh = {
    enable = true;
    flake = "/home/nixos";
  };

  # Steam
  programs.steam.enable = true;
  programs.gamemode.enable = true;

  # programs.firefox.enable = true;

  # KDE Connect — phone SMS + notification mirroring.
  # Opens UDP/TCP 1714-1764. Use `kdeconnect-app` (SMS) / `kdeconnect-indicator` (Sway tray).
  programs.kdeconnect.enable = true;

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    git
    gh
    gh-dash # `gh dash` — TUI dashboard for GitHub PRs/issues
    virt-viewer # SPICE/VNC client for libvirt VMs
    distrobox # run any Linux distro in a container, integrated with the host terminal (uses docker backend)
    networkmanagerapplet # nm-applet runs headless for captive-portal "Log in" notifications + nm-connection-editor
    gnome-control-center # GNOME Settings; wifi icon opens its Wi-Fi panel (join networks, eduroam/802.1X, saved nets)

    # iOS device tooling for xtool (cross-platform Xcode replacement)
    libimobiledevice # ideviceinfo, idevice_id, ifuse helpers
    ifuse            # mount iOS filesystem over usbmuxd
    usbmuxd          # CLI for the USB multiplexing daemon (service is services.usbmuxd)

    zoxide
    gamescope # Micro-compositor: isolates Unity/games from Wayland scaling so XWayland clients render at a fixed res with crisp 1:1 input mapping
    mangohud # In-game perf overlay (FPS/CPU/GPU/RAM) — toggle via Steam launch option
    (pkgs.callPackage ./librepods.nix {}) # AirPods control (noise/transparency, ear detection, battery, hearing aid)
    (pkgs.callPackage ./superfile-latest.nix {})
    yazi
    nodejs
    rustup
    uv
    (python3.withPackages (ps: with ps; [
      pynvim
      jupyter-client
      jupytext
      ipykernel
    ]))
    imagemagick
    fastfetch
    (pkgs.callPackage ./ollama-latest.nix {})
    # llama.cpp — pinned to upstream prebuilt Vulkan release (new archs like gemma4)
    (pkgs.callPackage ./llama-cpp-latest.nix {})
    codex
    (pkgs.callPackage ./claude-desktop-official.nix {}) # Official Anthropic Claude Desktop for Linux (beta, repackaged from apt .deb)
    cmatrix
    # ghostty (primary terminal; also provides terminfo for SSH from Mac).
    # Wrapped to force GTK's stable OpenGL renderer. GTK 4.20 defaults to the
    # Vulkan ("ngl") renderer, which deadlocks the whole single-process ghostty
    # daemon on this amdgpu.mes=0 box — every tab freezes at once and only pkill
    # clears it (brave, being multiprocess, self-recovers from the same stalls).
    # GSK_RENDERER=gl uses the mature OpenGL path. Wrapping the binary AND
    # rewriting the .desktop Exec covers keybind ($mod+Return), app-menu, and
    # termfilechooser launches; scoped to ghostty so no other GTK4 app is touched.
    (pkgs.symlinkJoin {
      name = "ghostty-gl";
      paths = [ pkgs.ghostty ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/ghostty --set GSK_RENDERER gl
        f=$out/share/applications/com.mitchellh.ghostty.desktop
        t=$(readlink -f "$f"); rm "$f"; cp "$t" "$f"; chmod +w "$f"
        substituteInPlace "$f" \
          --replace-fail ${pkgs.ghostty}/bin/ghostty $out/bin/ghostty
      '';
    })
    btop # Terminal dashboard (responsive, CPU/RAM/temp/disk/network)
    lm_sensors # Hardware temperature sensors
    thinkfan # ThinkPad fan curve control (driven by /etc/thinkfan*.conf)
    powertop # Power-consumption profiler (also drives powerManagement.powertop)
    ryzenadj # AMD Ryzen TDP/undervolt control (test values manually before scripting)
    stress-ng # CPU stress (used by undervolt-overnight to verify stability)
    # `tlp` CLI (tlp-stat, etc.) is installed by services.tlp.enable above.

    # Switch between balanced and performance fan profiles instantly.
    # Persists choice in /var/lib/thinkfan-mode so it survives reboots.
    (pkgs.writeShellScriptBin "thinkfan-mode" ''
      set -eu
      case "''${1:-}" in
        balanced|performance) ;;
        *) echo "usage: thinkfan-mode {balanced|performance}" >&2; exit 1 ;;
      esac
      echo "$1" | sudo tee /var/lib/thinkfan-mode > /dev/null
      sudo systemctl restart thinkfan.service
      echo "thinkfan: $1"
    '')
    appimage-run # FHS wrapper so AppImages run on NixOS
    # Recordly — open-source screen recorder (Electron AppImage in ~/Applications)
    # Force native Wayland (Ozone) so the floating control bar's hover/overlay
    # behaves on Hyprland — XWayland override-redirect windows drop enter/leave
    # events, which makes the recording buttons vanish on hover.
    (pkgs.writeShellScriptBin "recordly" ''
      exec ${pkgs.appimage-run}/bin/appimage-run "$HOME/Applications/Recordly-1.3.4-beta.AppImage" \
        --ozone-platform-hint=auto \
        --enable-features=WaylandWindowDecorations,UseOzonePlatform \
        --ozone-platform=wayland \
        "$@"
    '')
    # Cursor — AI code editor (Electron AppImage in ~/Applications, version newer
    # than nixpkgs' code-cursor). Force native Wayland (Ozone) for Hyprland.
    (pkgs.writeShellScriptBin "cursor" ''
      exec ${pkgs.appimage-run}/bin/appimage-run "$HOME/Applications/Cursor-3.7.42-x86_64.AppImage" \
        --ozone-platform-hint=auto \
        --enable-features=WaylandWindowDecorations,UseOzonePlatform \
        --ozone-platform=wayland \
        "$@"
    '')
    rofi # Wayland-native app launcher
    pulseaudio # pactl CLI for managing audio profiles
    protonvpn-gui # VPN with free non-US servers
    fortune
    cowsay
    # wineWowPackages.stable  # temporarily skipped — cache miss causing long rebuild
    # winetricks              # depends on wine; re-enable with wineWowPackages.stable
    openssh      # ssh client (sshd server stays disabled via services.openssh.enable = false)
    authenticator # GNOME Authenticator — TOTP/HOTP 2FA codes

    # ROCm toolchain (gfx1150 / Radeon 860M)
    clinfo
    rocmPackages.rocminfo        # rocminfo — verify GPU is detected
    rocmPackages.rocm-smi        # rocm-smi — monitor GPU usage/temps
    rocmPackages.clr             # HIP runtime
    rocmPackages.hipcc           # hipcc compiler wrapper (for writing HIP/ROCm kernels)
    rocmPackages.hip-common
    rocmPackages.rocblas         # BLAS (useful for llama.cpp HIP builds)
    rocmPackages.rocrand
    rocmPackages.rocprim
    rocmPackages.rocthrust
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # SSH: outbound client only, no inbound server.
  services.openssh.enable = false;

  # Fail2ban — disabled since sshd is off (default jail watches sshd logs).
  services.fail2ban.enable = false;

  # Tailscale: auto-started at boot. tailscaled comes up, then a oneshot runs
  # `tailscale up` to bring the interface online. Outbound-only — inbound SSH is
  # blocked because services.openssh.enable = false above.
  # Do NOT pass --ssh to `tailscale up` (would enable Tailscale SSH server).
  services.tailscale.enable = true;
  networking.firewall.trustedInterfaces = [ "tailscale0" ];

  # `tailscale up` at boot. Best-effort: if it fails (no auth, no net), boot
  # continues — the unit doesn't block anything and won't be restarted.
  systemd.services.tailscale-autoconnect = {
    description = "Automatic tailscale up at boot";
    after = [ "tailscaled.service" "network-online.target" ];
    wants = [ "tailscaled.service" "network-online.target" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      # `|| true` => any failure (no auth, no network) is swallowed so boot
      # continues cleanly and the unit never lands in a failed state.
      ExecStart = "${pkgs.bash}/bin/bash -c '${pkgs.tailscale}/bin/tailscale up || true'";
    };
  };

  # Enable Syncthing. Only auto-start on AC — saves 0.5–2 W on battery.
  # If you boot on battery and want sync, start manually:
  #   systemctl start syncthing
  # (ConditionACPower only gates startup; once running, it keeps going.)
  services.syncthing = {
    enable = true;
    user = "nixos";
    dataDir = "/home/nixos/ObsidianVault";
    configDir = "/home/nixos/.config/syncthing";
  };
  systemd.services.syncthing.unitConfig.ConditionACPower = true;

  # Docker
  virtualisation.docker.enable = true;
  virtualisation.docker.enableOnBoot = false;

  # libvirt / KVM for virt-manager
  virtualisation.libvirtd = {
    enable = true;
    qemu = {
      package = pkgs.qemu_kvm;
      runAsRoot = true;
      swtpm.enable = true;
    };
  };
  programs.virt-manager.enable = true;

  # Don't auto-start libvirt at boot (saves ~2W idle). The `omarchy` fish
  # function brings the whole stack up on demand; `omarchy-off` tears it down.
  systemd.services.libvirtd.wantedBy = lib.mkForce [];
  systemd.services.libvirt-guests.wantedBy = lib.mkForce [];
  systemd.sockets.libvirtd.wantedBy = lib.mkForce [];
  systemd.sockets.virtlogd.wantedBy = lib.mkForce [];
  systemd.sockets.virtlockd.wantedBy = lib.mkForce [];

  # Ollama: package available via systemPackages, but don't auto-start the service.
  # Run manually with `ollama serve` when needed.
  services.ollama = {
    enable = false;
    package = pkgs.callPackage ./ollama-latest.nix {};
  };

  # Allow btop to read CPU power (RAPL) for watt display
  systemd.tmpfiles.rules = [
    "z /sys/class/powercap/intel-rapl:*/energy_uj 0444 root root -"
    "z /sys/class/powercap/intel-rapl:*:*/energy_uj 0444 root root -"
    # Many ROCm tools hardcode /opt/rocm; symlink to the Nix store path
    "L+ /opt/rocm - - - - ${pkgs.rocmPackages.clr}"
    # Kill the red dot on the lid logo at boot
    "w /sys/class/leds/tpacpi::lid_logo_dot/brightness - - - - 0"
  ];

  # Firewall — enabled by default, allow Tailscale and Syncthing
  networking.firewall = {
    enable = true;
    allowedTCPPorts = [ 22000 ]; # Syncthing transfer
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
