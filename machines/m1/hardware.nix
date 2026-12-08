# Placeholder until install. On the machine, after mounting:
#   nixos-generate-config --root /mnt --show-hardware-config > machines/m1/hardware.nix
# The ESP is the one the asahi installer made, so its uuid is only known there.
#
# Root is btrfs on purpose. The linux partition sits at the end of the disk,
# past the asahi stub and the ESP, so if macOS gives up space later it lands
# on the wrong side of us. btrfs takes it anyway: make a partition there and
#   btrfs device add /dev/nvme0n1pN /
# Keep compress=zstd and noatime when regenerating this file.
{ ... }:

{
  boot.initrd.availableKernelModules = [ "usb_storage" "sdhci_pci" ];

  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "btrfs";
    options = [ "compress=zstd" "noatime" ];
  };
  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/CHANGE-ME";
    fsType = "vfat";
    options = [ "fmask=0022" "dmask=0022" ];
  };
}
