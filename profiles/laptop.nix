{ root, ... }:
{
  imports = [
    ./workstation.nix
    (root + /nixos/services/logind.nix)
  ];

  home-manager.sharedModules = [ (root + /home-manager/systemd/battery.nix) ];
}
