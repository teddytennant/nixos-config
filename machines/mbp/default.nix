# MacBook Pro 16" (M1 Pro, 16GB), the macOS side. Same laptop as ../m1 if
# asahi is on the other partition.
#
# cli tools come from nix (../../home); this is just what brew still does
# better: mac apps, xcode tooling, and things nixpkgs doesn't have or ships
# broken on darwin.
{ ... }:

{
  system.stateVersion = 6;

  homebrew.brews = [
    "fish" # login shell; /opt/homebrew/bin/fish is in /etc/shells
    "charmbracelet/tap/freeze"
    "go"
    "gradle"
    "graphviz"
    "herdr"
    "jupyterlab"
    "libmtp"
    "lima"
    "mas"
    "mole"
    "openjdk@21"
    "openvpn"
    "poppler"
    "protobuf"
    "resvg"
    "signal-cli"
    "smartmontools"
    "sox"
    "tailscale"
    "uv"
    "whisper.cpp"
    "xcodegen"
    "xcodes"
    "zig"
  ];

  homebrew.casks = [
    "nikitabobko/tap/aerospace"
    "anomalyco/tap/hex"
    "android-commandlinetools"
    "android-platform-tools"
    "balenaetcher"
    "brave-browser"
    "cursor"
    "font-iosevka-nerd-font"
    "font-jetbrains-mono"
    "gcc-arm-embedded"
    "ghostty"
    "grok-build-app"
    "kicad"
    "openscad@snapshot"
    "protonvpn"
    "signal"
    "t3-code"
    "visual-studio-code"
    "zed"
    "zen"
  ];
}
