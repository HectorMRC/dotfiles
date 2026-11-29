{ root, ... }:
{
  imports = [
    (root + /nixos/services/comin.nix)
    (root + /nixos/services/hdd-power.nix)
  ];
}
