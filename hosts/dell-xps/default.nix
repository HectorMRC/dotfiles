{ root, ... }:
let
  home = root + /home-manager;
in
{
  imports = [
    ./hardware.nix
    (root + /profiles/base.nix)
    (root + /profiles/laptop.nix)
    (root + /nixos/netbird.nix)
  ];

  home-manager.sharedModules = [
    (home + "/latex.nix")
    (home + "/proton-drive.nix")
    (home + "/desktop/office.nix")
    {
      version-control-system.user = {
        name = "HectorMRC";
        email = "thehector1593@gmail.com";
      };
    }
  ];
}
