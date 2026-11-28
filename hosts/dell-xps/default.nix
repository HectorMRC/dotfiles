{ root, ... }:
let
  home = root + /home-manager;
in
{
  imports = [
    ./hardware.nix
    (root + /profiles/base.nix)
    (root + /profiles/laptop.nix)
    (root + /nixos/networking/netbird.nix)
  ];

  system.stateVersion = "25.11";

  home-manager.sharedModules = [
    (home + "/apps/latex.nix")
    (home + "/apps/office.nix")
    (home + "/apps/proton-drive.nix")
    {
      home.stateVersion = "25.11";

      version-control-system.user = {
        name = "HectorMRC";
        email = "thehector1593@gmail.com";
      };
    }
  ];
}
