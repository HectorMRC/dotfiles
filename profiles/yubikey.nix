{ root, ... }:
let
  nixos = root + /nixos;
in
{
  imports = [
    (nixos + "/yubikey.nix")
  ];
}
