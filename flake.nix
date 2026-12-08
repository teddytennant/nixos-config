{
  description = "teddy's machines";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    # the mac. master tracks unstable, same as nixpkgs above.
    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    # prebuilt index so `, cowsay` runs anything without installing it
    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

    # rex itself, from superlogical. preview channel until there's a stable.
    rex.url = "https://pkgs.superlogical.com/rex/nix/preview.tar.gz";

    # asahi kernel, m1n1, u-boot, gpu driver
    apple-silicon.url = "github:nix-community/nixos-apple-silicon";
    apple-silicon.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { nixpkgs, ... }@inputs:
    let
      mkSystem = import ./lib/mksystem.nix { inherit nixpkgs inputs; };
    in {
      nixosConfigurations = {
        p14s = mkSystem "p14s" { system = "x86_64-linux";  user = "teddy"; };
        m1   = mkSystem "m1"   { system = "aarch64-linux"; user = "teddy"; };
      };

      darwinConfigurations = {
        mbp = mkSystem "mbp" { system = "aarch64-darwin"; user = "teddytennant"; darwin = true; };
      };
    };
}
