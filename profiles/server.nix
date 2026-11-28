{ root, ... }:
{
  imports = [
    (root + /nixos/comin.nix)
    (root + /nixos/hdd-power.nix)
  ];
}
