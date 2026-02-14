{ stdenv, fetchzip, autoPatchelfHook }:

stdenv.mkDerivation rec {
  pname = "superfile";
  version = "1.5.0";

  src = fetchzip {
    url = "https://github.com/yorukot/superfile/releases/download/v${version}/superfile-linux-v${version}-amd64.tar.gz";
    sha256 = "sha256-AzHBXrOELD6cHRpYYI0cW0vDivummAJ97hFl0Mz8+Tk=";
    stripRoot = false;
  };

  nativeBuildInputs = [ autoPatchelfHook ];

  buildInputs = [ stdenv.cc.cc.lib ];

  installPhase = ''
    mkdir -p $out/bin
    cp dist/superfile-linux-v${version}-amd64/spf $out/bin/superfile
    chmod +x $out/bin/superfile
  '';

  meta = {
    description = "Pretty fancy and modern terminal file manager";
    homepage = "https://github.com/yorukot/superfile";
    mainProgram = "superfile";
  };
}
