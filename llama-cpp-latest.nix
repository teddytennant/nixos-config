{ pkgs, lib, stdenv, autoPatchelfHook, makeWrapper, fetchurl, vulkan-loader, openssl }:

stdenv.mkDerivation rec {
  pname = "llama-cpp";
  version = "b8849";

  src = fetchurl {
    url = "https://github.com/ggml-org/llama.cpp/releases/download/${version}/llama-${version}-bin-ubuntu-vulkan-x64.tar.gz";
    sha256 = "0piivp2hpg4h2cbpw8p659ghnbirrn5mgm7m9j6p5fsviq8hrkh0";
  };

  sourceRoot = ".";

  nativeBuildInputs = [ autoPatchelfHook makeWrapper ];

  buildInputs = [ stdenv.cc.cc.lib vulkan-loader openssl ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out/libexec/llama-cpp $out/bin
    cp -a llama-${version}/. $out/libexec/llama-cpp/
    # Binaries are everything executable that doesn't look like a shared object.
    for f in $out/libexec/llama-cpp/*; do
      base=$(basename "$f")
      case "$base" in
        *.so|*.so.*) : ;;  # leave libs in libexec
        *)
          if [ -f "$f" ] && [ -x "$f" ]; then
            ln -s "$f" $out/bin/"$base"
          fi
          ;;
      esac
    done
    runHook postInstall
  '';

  # Wrap each binary so LD_LIBRARY_PATH picks up the vendored libs + vulkan loader.
  # Backend discovery in llama.cpp uses /proc/self/exe's dirname, which (since we
  # only symlinked bin/*) resolves to $out/libexec/llama-cpp — same dir as the .so
  # backends, so libggml-vulkan.so / libggml-cpu-*.so are found automatically.
  postFixup = ''
    for b in $out/libexec/llama-cpp/*; do
      base=$(basename "$b")
      case "$base" in
        *.so|*.so.*) continue ;;
      esac
      if [ -f "$b" ] && [ -x "$b" ] && [ ! -L "$b" ]; then
        wrapProgram "$b" \
          --prefix LD_LIBRARY_PATH : "$out/libexec/llama-cpp:${lib.makeLibraryPath [ vulkan-loader ]}"
      fi
    done
  '';

  meta = with lib; {
    description = "Inference of LLaMA model in pure C/C++ (Vulkan prebuilt)";
    homepage = "https://github.com/ggml-org/llama.cpp";
    license = licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "llama-cli";
  };
}
