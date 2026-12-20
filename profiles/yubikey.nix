{ root, ... }:
let
  nixos = root + /nixos;
  home = root + /home-manager;
in
{
  imports = [
    (nixos + "/security/polkit.nix")
    (nixos + "/yubikey.nix")
  ];

  home-manager.sharedModules = [
    (home + "/yubikey.nix")
  ];
}
