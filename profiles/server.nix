{ root, ... }:
{
  imports = [
    (root + /nixos/services/comin.nix)
    (root + /nixos/services/hd-idle.nix)
    (root + /nixos/services/opentelemetry-collector.nix)
  ];
}
