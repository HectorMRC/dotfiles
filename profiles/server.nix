{ root, ... }:
{
  imports = [
    (root + /nixos/services/comin.nix)
    (root + /nixos/services/hdd-power.nix)
    (root + /nixos/services/opentelemetry-collector.nix)
  ];
}
