# Local models first, cloud agents in a box.
#
# `llm` serves a gguf from ~/models on 127.0.0.1:8080 (vulkan, the 860M does
# fine with 8-14B). `jail claude` / `jail codex` runs an agent that can see the
# repo it's in and the network, and nothing else in $HOME. Both scripts are in
# ../bin.
{ pkgs, user, ... }:

{
  home-manager.users.${user}.home.packages = with pkgs; [
    llama-cpp-vulkan
    bubblewrap
    claude-code
    codex
    uv
  ];
}
