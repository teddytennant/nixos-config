# ThinkPad P14s Gen 6, Ryzen + Radeon 860M. LUKS on ext4, unlocked by TPM.
{ pkgs, user, ... }:

let
  # the one thing on this box allowed to write battery thresholds
  charge-limit = pkgs.writeShellScriptBin "charge-limit" ''
    set -eu
    stop=''${1:?usage: charge-limit 80|100}
    case $stop in 80|100) ;; *) echo "80 or 100" >&2; exit 1 ;; esac
    bat=/sys/class/power_supply/BAT0
    # driver refuses start > stop, so order the writes
    if [ "$stop" -lt "$(cat $bat/charge_control_end_threshold)" ]; then
      echo $((stop - 5)) > $bat/charge_control_start_threshold
      echo $stop > $bat/charge_control_end_threshold
    else
      echo $stop > $bat/charge_control_end_threshold
      echo $((stop - 5)) > $bat/charge_control_start_threshold
    fi
    echo $stop > /var/lib/charge-limit
  '';
in
{
  imports = [
    ./hardware.nix
    ../../modules/desktop.nix
    ../../modules/ai.nix
  ];

  system.stateVersion = "25.11";

  # If the amdgpu "VPE queue reset failed" hang comes back, pin
  # pkgs.linuxPackages_6_12 here.
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.initrd.luks.devices.cryptroot.crypttabExtraOpts = [ "tpm2-device=auto" ];
  boot.initrd.kernelModules = [ "amdgpu" ];
  fileSystems."/".options = [ "noatime" ];

  boot.kernelParams = [
    "pcie_aspm.policy=powersupersave"
    # nvme_core with an underscore. "nvme.core" is silently ignored.
    "nvme_core.default_ps_max_latency_us=6000"
    "nmi_watchdog=0"
  ];

  services.tlp = {
    enable = true;
    settings = {
      CPU_SCALING_GOVERNOR_ON_AC = "performance";
      CPU_SCALING_GOVERNOR_ON_BAT = "powersave";
      CPU_ENERGY_PERF_POLICY_ON_AC = "performance";
      CPU_ENERGY_PERF_POLICY_ON_BAT = "power";
      CPU_BOOST_ON_AC = 1;
      CPU_BOOST_ON_BAT = 0;
      PLATFORM_PROFILE_ON_AC = "performance";
      PLATFORM_PROFILE_ON_BAT = "low-power";
      RUNTIME_PM_ON_AC = "auto";
      RUNTIME_PM_ON_BAT = "auto";
      PCIE_ASPM_ON_AC = "powersupersave";
      PCIE_ASPM_ON_BAT = "powersupersave";
      AMDGPU_ABM_LEVEL_ON_AC = 0;
      AMDGPU_ABM_LEVEL_ON_BAT = 3;
      # the codec pops when it wakes. 0.3W is worth not hearing that.
      SOUND_POWER_SAVE_ON_AC = 0;
      SOUND_POWER_SAVE_ON_BAT = 0;
    };
  };

  # 80% unless told otherwise. `charge 100` before a flight.
  environment.systemPackages = [ charge-limit ];
  security.sudo-rs.extraRules = [{
    users = [ user ];
    commands = [{
      command = "/run/current-system/sw/bin/charge-limit";
      options = [ "NOPASSWD" ];
    }];
  }];
  systemd.services.charge-limit = {
    wantedBy = [ "multi-user.target" ];
    serviceConfig.Type = "oneshot";
    script = ''
      ${charge-limit}/bin/charge-limit "$(cat /var/lib/charge-limit 2>/dev/null || echo 80)"
    '';
  };

  # touch the sensor instead of typing a password for sudo. the lock screen
  # and greeter stay password-only: pam_fprintd blocks the password prompt there.
  services.fprintd.enable = true;
  security.pam.services.sudo.fprintAuth = true;
  security.pam.services.greetd.fprintAuth = false;
  security.pam.services.hyprlock.fprintAuth = false;

  services.logind.settings.Login = {
    HandlePowerKey = "lock";
    HandlePowerKeyLongPress = "poweroff";
    HandleLidSwitch = "suspend";
  };

  hardware.cpu.amd.updateMicrocode = true;

  programs.steam.enable = true;
}
