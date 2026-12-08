# Me, on a mac. The linux half of this is desktop.nix.
{ config, ... }:

let
  link = path: config.lib.file.mkOutOfStoreSymlink
    "${config.home.homeDirectory}/nixos/dotfiles/${path}";
in
{
  # fish is the shell here, bash on linux. the config is a plain file.
  xdg.configFile."fish/config.fish".source = link "fish/config.fish";
}
