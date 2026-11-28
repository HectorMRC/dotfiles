{ root, ... }:
{
  imports = [
    ./hardware.nix
    (root + /profiles/base.nix)
    (root + /profiles/server.nix)
    (root + /nixos/immich.nix)
    (root + /nixos/netbird.nix)
    (root + /nixos/containers/cloudflared.nix)
  ];

  home-manager.sharedModules = [
    {
      version-control-system.user = {
        name = "HectorMRC";
        email = "thehector1593@gmail.com";
      };
    }
  ];
}
