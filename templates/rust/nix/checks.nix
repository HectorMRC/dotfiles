{ pkgs, root }:
let
  inherit (pkgs) lib;

  common = {
    installPhase = "mkdir $out";
  };

  mkChecks = lib.mapAttrs (
    name: attrs: pkgs.stdenvNoCC.mkDerivation ({ name = "check-${name}"; } // common // attrs)
  );

  sourceWith =
    filesets:
    lib.fileset.toSource {
      inherit root;
      fileset = lib.fileset.unions filesets;
    };

  withExt = exts: lib.fileset.fileFilter (f: lib.any f.hasExt exts) root;
  withName = names: lib.fileset.fileFilter (f: lib.any (name: f.name == name) names) root;
in
mkChecks {
  actionlint = {
    src = sourceWith [ (root + /.github/workflows) ];
    nativeBuildInputs = [ pkgs.actionlint ];
    buildPhase = "actionlint -verbose .github/workflows/*";
  };

  cargo = {
    src = sourceWith [
      (withExt [ "rs" ])
      (withName [
        "Cargo.toml"
        "Cargo.lock"
        "rust-toolchain.toml"
        "rustfmt.toml"
      ])
    ];
    nativeBuildInputs = [
      pkgs.cargo
      pkgs.rustfmt
    ];
    buildPhase = ''
      cargo check --workspace --all-features --all-targets --frozen
      cargo fmt --all --check
    '';
  };

  nixfmt = {
    src = sourceWith [ (withExt [ "nix" ]) ];
    nativeBuildInputs = [ pkgs.nixfmt ];
    buildPhase = "find . -name '*.nix' -exec nixfmt --check {} +";
  };

  deadnix = {
    src = sourceWith [ (withExt [ "nix" ]) ];
    nativeBuildInputs = [ pkgs.deadnix ];
    buildPhase = "deadnix --fail";
  };

  statix = {
    src = sourceWith [ (withExt [ "nix" ]) ];
    nativeBuildInputs = [ pkgs.statix ];
    buildPhase = "statix check";
  };

  tombi = {
    src = sourceWith [ (withExt [ "toml" ]) ];
    nativeBuildInputs = [ pkgs.tombi ];
    buildPhase = ''
      tombi format --check --offline --verbose
      tombi lint --offline --verbose
    '';
  };

  yamllint = {
    src = sourceWith [
      (withExt [
        "yaml"
        "yml"
      ])
      (root + /.yamllint)
    ];
    nativeBuildInputs = [ pkgs.yamllint ];
    buildPhase = ''
      yamllint --list-files .
      yamllint --config-file .yamllint .
    '';
  };
}
