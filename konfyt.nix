{ lib
, stdenv
, fetchFromGitHub
, pkg-config
, qt5
, libjack2
, fluidsynth
, liblscp
, carla
, linuxsampler
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "konfyt";
  version = "1.6.2";

  src = fetchFromGitHub {
    owner = "noedigcode";
    repo = "konfyt";
    rev = "v${finalAttrs.version}";
    hash = "sha256-qbSUCpOVQdqeBLo/Zpd17pmzWO932CUV3nKli3eZBdQ=";
  };

  nativeBuildInputs = [
    pkg-config
    qt5.qmake
    qt5.wrapQtAppsHook
  ];

  buildInputs = [
    qt5.qtbase
    qt5.qtdeclarative # konfyt.pro: QT += qml (MIDI scripting)
    libjack2 # replaced at runtime by pipewire's libjack via LD_LIBRARY_PATH
    fluidsynth
    liblscp
    carla
  ];

  postPatch = ''
    # Carla's resource dir is hardcoded to the Debian path. Carla needs it to
    # load its internal plugins, which is how konfyt hosts SFZ layers.
    substituteInPlace src/konfytCarlaEngine.cpp \
      --replace-fail '/usr/lib/lv2/carla.lv2/resources/' '${carla}/share/carla/resources/'

    substituteInPlace desktopentry/konfyt.desktop \
      --replace-fail 'Exec=/usr/bin/konfyt' 'Exec=konfyt'
  '';

  # konfyt.pro declares no INSTALLS target.
  installPhase = ''
    runHook preInstall

    install -Dm755 konfyt -t $out/bin
    install -Dm644 desktopentry/konfyt.desktop -t $out/share/applications
    install -Dm644 desktopentry/konfyt.png \
      $out/share/icons/hicolor/128x128/apps/konfyt.png

    runHook postInstall
  '';

  # konfytLscp.cpp starts a bare "linuxsampler" when no LSCP server answers.
  qtWrapperArgs = [ "--prefix PATH : ${lib.makeBinPath [ linuxsampler ]}" ];

  meta = {
    description = "Digital keyboard workstation: patch-based live performance host for SFZ, SF2 and plugins";
    homepage = "https://github.com/noedigcode/konfyt";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
    mainProgram = "konfyt";
  };
})
