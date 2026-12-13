{ root, ... }:
let
  home = root + /home-manager;
in
{
  imports = [
    ./hardware.nix
    (root + /profiles/base.nix)
    (root + /profiles/laptop.nix)
    (root + /profiles/yubikey.nix)
    (root + /nixos/services/netbird.nix)
  ];

  system.stateVersion = "25.11";

  home-manager.sharedModules = [
    (home + "/packages/latex.nix")
    (home + "/packages/office.nix")
    (home + "/packages/proton-drive.nix")
    {
      home.stateVersion = "25.11";

      version-control-system.user = {
        name = "HectorMRC";
        email = "thehector1593@gmail.com";
      };
    }
  ];
}
