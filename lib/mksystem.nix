# One machine = machines/<name> + everything every machine of its kind gets.
# The only difference between a mac and a linux box is which builder and which
# base module; the rest (home-manager, user, pkgs) is shared.
{ nixpkgs, inputs }:

name: { system, user, darwin ? false }:

let
  build = if darwin then inputs.nix-darwin.lib.darwinSystem else nixpkgs.lib.nixosSystem;
  hm    = if darwin then inputs.home-manager.darwinModules else inputs.home-manager.nixosModules;
in
build {
  specialArgs = { inherit inputs user; };
  modules = [
    ../machines/${name}
    (if darwin then ../modules/darwin.nix else ../modules/nixos.nix)
    hm.home-manager
    {
      nixpkgs.hostPlatform = system;
      nixpkgs.config.allowUnfree = true;

      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        backupFileExtension = "bak";
        extraSpecialArgs = { inherit inputs user; };
        users.${user} = ../home;
      };
    }
    # macs keep the name you gave them in System Settings (tailscale and
    # bonjour already know it); linux boxes are named after their config.
    (if darwin then { } else { networking.hostName = name; })
  ];
}
