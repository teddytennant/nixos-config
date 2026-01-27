{ pkgs, lib, stdenv, autoPatchelfHook, makeWrapper, fetchurl, zstd, zlib }:

stdenv.mkDerivation rec {
  pname = "ollama";
  version = "0.15.2";

  src = fetchurl {
    url = "https://github.com/ollama/ollama/releases/download/v${version}/ollama-linux-amd64.tar.zst";
    sha256 = "sha256-RF+u48o7l8FY5CyZ5arrtgss7aGBMDl8F/qisk4Vbis=";
  };

  sourceRoot = ".";

  nativeBuildInputs = [ autoPatchelfHook makeWrapper zstd ];

  buildInputs = [ stdenv.cc.cc.lib zlib ];

  # Ignore missing CUDA dependencies since we're using CPU mode
  autoPatchelfIgnoreMissingDeps = [ "libcuda.so.1" ];

  unpackPhase = ''
    mkdir -p $sourceRoot
    cd $sourceRoot
    zstd -d $src -o ollama.tar
    tar -xf ollama.tar
  '';

  installPhase = ''
    mkdir -p $out
    cp -r bin $out/
    cp -r lib $out/ 2>/dev/null || true

    chmod +x $out/bin/ollama
  '';

  postFixup = ''
    wrapProgram $out/bin/ollama \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath [ stdenv.cc.cc.lib zlib ]}"
  '';

  meta = with lib; {
    description = "Get up and running with large language models locally";
    homepage = "https://ollama.ai";
    license = licenses.mit;
    platforms = platforms.linux;
    mainProgram = "ollama";
  };
}
