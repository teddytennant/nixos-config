{ lib
, stdenv
, fetchFromGitHub
, cmake
, pkg-config
, qt6
, openssl
, libpulseaudio
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "librepods";
  version = "0-unstable-2026-05-06";

  src = fetchFromGitHub {
    owner = "kavishdevar";
    repo = "librepods";
    rev = "216c97f9cac4abcdd83cad391e06a77461c43261";
    hash = "sha256-Dqt4FJV8FWNu9oYt0T938aOTcoNa0vPqB5gH2D7Ewjw=";
  };

  sourceRoot = "${finalAttrs.src.name}/linux";

  nativeBuildInputs = [
    cmake
    pkg-config
    qt6.qttools
    qt6.wrapQtAppsHook
  ];

  buildInputs = [
    qt6.qtbase
    qt6.qtdeclarative
    qt6.qtconnectivity
    qt6.qtmultimedia
    qt6.qtsvg
    openssl
    libpulseaudio
  ];

  meta = {
    description = "Native Linux app to control AirPods (noise control, ear detection, battery, hearing aid)";
    homepage = "https://github.com/kavishdevar/librepods";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    mainProgram = "librepods";
  };
})
