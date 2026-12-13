{ root, ... }:
let
  nixos = root + /nixos;
  home = root + /home-manager;
in
{
  imports = [
    (nixos + "/yubikey.nix")
  ];

  home-manager.sharedModules = [
    (home + "/yubikey.nix")
  ];
}
