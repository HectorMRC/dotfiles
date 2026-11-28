{ root, ... }:
{
  imports = [
    ./workstation.nix
    (root + /nixos/logind.nix)
  ];

  home-manager.sharedModules = [ (root + /home-manager/desktop/battery.nix) ];
}
