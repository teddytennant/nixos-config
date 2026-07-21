{ lib
, stdenv
, fetchurl
, dpkg
, buildFHSEnv
, runCommand
, OVMF
, qemu_kvm
}:

# Official Claude Desktop for Linux (Anthropic, beta — released 2026-06-30).
# Repackages Anthropic's official amd64 .deb from their apt repo into an FHS
# wrapper. Replaces the former aaddrick/claude-desktop-debian community port.
#
# Bump: grab the newest version + Filename + SHA256 from
#   https://downloads.claude.ai/claude-desktop/apt/stable/dists/stable/main/binary-amd64/Packages
# then `nix hash convert --hash-algo sha256 <sha256>` for the SRI hash below.

let
  pname = "claude-desktop";
  version = "1.17377.0";

  src = fetchurl {
    url = "https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop/claude-desktop_${version}_amd64.deb";
    hash = "sha256-VjyN+O47lXyiNBFZgDhulgAH7Yz8jMBMd9WKjUP2wBg=";
  };

  # Unpack the official .deb's payload (/usr tree) verbatim.
  unpacked = stdenv.mkDerivation {
    pname = "${pname}-unpacked";
    inherit version src;
    nativeBuildInputs = [ dpkg ];
    # Stream the payload through tar without restoring perms — the sandbox can't
    # set chrome-sandbox's setuid bit, and we don't need it (runs --no-sandbox).
    unpackPhase = "dpkg-deb --fsys-tarfile $src | tar -x --no-same-permissions --no-same-owner";
    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -r usr/* $out/
      runHook postInstall
    '';
    # Prebuilt Electron binary; leave its ELF interpreter alone (FHS provides it).
    dontPatchELF = true;
    dontStrip = true;
    dontFixup = true;
  };

  # Cowork boots a microVM and looks for OVMF firmware at hardcoded Debian paths
  # (/usr/share/OVMF/OVMF_CODE_4M.fd, OVMF_CODE.fd, OVMF_VARS.fd). Inside the FHS
  # sandbox those resolve from any targetPkgs' /share, so expose the nixpkgs
  # firmware under those exact names. (virtiofsd is bundled in the app.)
  ovmfShim = runCommand "cowork-ovmf-paths" { } ''
    mkdir -p $out/share/OVMF
    ln -s ${OVMF.fd}/FV/OVMF_CODE.fd $out/share/OVMF/OVMF_CODE.fd
    ln -s ${OVMF.fd}/FV/OVMF_CODE.fd $out/share/OVMF/OVMF_CODE_4M.fd
    ln -s ${OVMF.fd}/FV/OVMF_VARS.fd $out/share/OVMF/OVMF_VARS.fd
    ln -s ${OVMF.fd}/FV/OVMF_VARS.fd $out/share/OVMF/OVMF_VARS_4M.fd
  '';
in
buildFHSEnv {
  name = pname;

  # Runtime libraries Electron/Chromium dlopen at startup.
  targetPkgs = pkgs: (with pkgs; [
    unpacked
    # Cowork microVM backend: QEMU + OVMF firmware + virtiofsd. The app bundles a
    # virtiofsd but only uses it on Ubuntu 22; elsewhere it probes the system for
    # /usr/bin/virtiofsd, so provide nixpkgs' (lands there via the FHS merge).
    qemu_kvm ovmfShim virtiofsd libseccomp libcap
    glib nss nspr at-spi2-atk at-spi2-core cups dbus expat
    libdrm libgbm mesa libglvnd
    gtk3 pango cairo gdk-pixbuf
    libsecret libnotify
    alsa-lib
    libxkbcommon
    libxscrnsaver libxtst libxcb libxshmfence
    libx11 libxcomposite libxcursor libxdamage libxext libxfixes
    libxi libxrandr libxrender
    systemd
    stdenv.cc.cc.lib
  ]);

  # chrome-sandbox needs a setuid bit we can't grant in the nix store, so the
  # bundled Electron binary runs with --no-sandbox (standard for Electron on Nix).
  # Args from the .desktop launcher (e.g. claude:// URIs) are forwarded.
  runScript = "/usr/lib/claude-desktop/claude-desktop --no-sandbox";

  # Surface the official .desktop entry and icons for the app launcher.
  extraInstallCommands = ''
    mkdir -p $out/share
    cp -r ${unpacked}/share/applications $out/share/
    cp -r ${unpacked}/share/icons $out/share/
  '';

  meta = with lib; {
    description = "Official Claude Desktop application for Linux (beta)";
    homepage = "https://claude.ai";
    license = licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "claude-desktop";
  };
}
