{ root, ... }:
{
  imports = [
    (root + /nixos/services/comin.nix)
    (root + /nixos/services/opentelemetry-collector.nix)
    (root + /nixos/services/udev.nix)
  ];
}
