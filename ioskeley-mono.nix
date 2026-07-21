{ stdenvNoCC, fetchurl, unzip }:

stdenvNoCC.mkDerivation rec {
  pname = "ioskeley-mono-nerdfont";
  version = "2.0.0";

  src = fetchurl {
    url = "https://github.com/ahatem/IoskeleyMono/releases/download/v${version}/IoskeleyMono-NerdFont.zip";
    sha256 = "1dms1y01w469fzlh9dgmv7fydgfrfgdfrrmp4lw5fmhw7a67b0v8";
  };

  nativeBuildInputs = [ unzip ];
  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    install -Dm644 -t $out/share/fonts/truetype/ioskeley-mono */*.ttf
    runHook postInstall
  '';

  meta = {
    description = "Free Berkeley Mono alternative built from Iosevka (Nerd Font patched)";
    homepage = "https://github.com/ahatem/IoskeleyMono";
  };
}
