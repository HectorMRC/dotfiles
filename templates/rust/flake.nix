{
  inputs = {
    flake-utils.url = "github:numtide/flake-utils";
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    rust-overlay.url = "github:oxalica/rust-overlay";
  };

  outputs =
    {
      # deadnix: skip
      self,
      nixpkgs,
      rust-overlay,
      flake-utils,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;

          overlays = [ (import rust-overlay) ];
        };

        root = ./.;
        checks = import (root + /nix/checks.nix) {
          inherit pkgs root;
        };
      in
      {
        inherit checks;

        devShells.default = pkgs.mkShell {
          nativeBuildInputs = with pkgs; [
            actionlint
            nixd
            nixfmt
            pkg-config
            (rust-bin.fromRustupToolchainFile ./rust-toolchain.toml)
            tombi
            yamllint
          ];
        };
      }
    );
}
