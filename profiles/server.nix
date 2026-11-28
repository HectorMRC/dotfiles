{ root, ... }:
{
  imports = [
    (root + /nixos/hardware/hdd-power.nix)
    (root + /nixos/services/comin.nix)
  ];
}
