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
    (home + "/latex.nix")
    (home + "/proton-drive.nix")
    (home + "/desktop/office.nix")
    {
      home.stateVersion = "25.11";

      version-control-system.user = {
        name = "HectorMRC";
        email = "thehector1593@gmail.com";
      };
    }
  ];
}
