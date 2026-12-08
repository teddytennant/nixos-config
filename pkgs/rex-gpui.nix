# rex-gpui: rex client on zed's gpui. Sessions live in a title-bar menu, no
# sidebar. Not in nixpkgs; pinned to a commit because upstream is one person
# and libghostty-vt's C API still moves (it doesn't build against ghostty main).
{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  makeWrapper,
  libghostty-vt,
  openssl,
  fontconfig,
  freetype,
  libxkbcommon,
  wayland,
  vulkan-loader,
  libx11,
  libxcb,
  libxcursor,
  libxi,
  libxrandr,
}:

rustPlatform.buildRustPackage {
  pname = "rex-gpui";
  version = "0.1.0-unstable-2026-11-18";

  src = fetchFromGitHub {
    owner = "Adityabhaskar685";
    repo = "rex-gpui";
    rev = "35bea57d2e1b09b0f872ca6757a5b2845ebb9fc7";
    hash = "sha256-wpCNq8hrFJsadGM7N8gaTV/TQv+B8ucqej9TS0Gf4ok=";
  };

  cargoHash = "sha256-ejgHQUKKC+HroWV2GlpI9NxfLoEagzwJ3kq5cI3xOAM=";

  nativeBuildInputs = [ pkg-config makeWrapper rustPlatform.bindgenHook ];
  buildInputs = [ libghostty-vt openssl fontconfig freetype libxkbcommon wayland libx11 libxcb ];

  # gpui dlopens these at runtime
  postFixup = ''
    wrapProgram $out/bin/rex-gpui --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [
      vulkan-loader wayland libxkbcommon libx11 libxcb libxcursor libxi libxrandr
    ]}
    install -Dm644 packaging/rex-gpui.desktop -t $out/share/applications
    install -Dm644 packaging/rex-gpui.svg $out/share/icons/hicolor/scalable/apps/rex-gpui.svg
  '';

  doCheck = false;

  meta = {
    description = "Linux desktop client for the Rex terminal multiplexer, on GPUI";
    homepage = "https://github.com/Adityabhaskar685/rex-gpui";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "rex-gpui";
  };
}
