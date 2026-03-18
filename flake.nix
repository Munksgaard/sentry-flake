{
  description = "Sentry CLI - the new command-line interface for Sentry (cli.sentry.dev)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    bun2nix = {
      url = "github:nix-community/bun2nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      bun2nix,
    }:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; config = { allowUnfree = true; }; };
          bun2nixLib = bun2nix.packages.${system}.bun2nix;
        in
        {
          sentry = pkgs.callPackage ./package.nix {
            inherit bun2nixLib;
          };
          default = self.packages.${system}.sentry;
        }
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            packages = [ pkgs.jujutsu ];
          };
        }
      );
    };
}
