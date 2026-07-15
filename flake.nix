{
  description = "Sentry CLI - the new command-line interface for Sentry (cli.sentry.dev)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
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
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfree = true;
          };
        in
        {
          sentry = pkgs.callPackage ./package.nix { };
          default = self.packages.${system}.sentry;
        }
      );

      apps = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          update = pkgs.writeShellApplication {
            name = "update-sentry";
            runtimeInputs = [ pkgs.nix-update ];
            text = ''
              nix-update sentry --flake
            '';
          };
        in
        {
          update = {
            type = "app";
            program = "${update}/bin/update-sentry";
          };
        }
      );

      devShells = forAllSystems (system: {
        default = nixpkgs.legacyPackages.${system}.mkShell {
          packages = [ nixpkgs.legacyPackages.${system}.jujutsu ];
        };
      });
    };
}
