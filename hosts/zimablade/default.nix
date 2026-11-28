{ root, ... }:
{
  imports = [
    ./hardware.nix
    (root + /profiles/base.nix)
    (root + /profiles/server.nix)
    # (root + /nixos/networking/netbird.nix)
    (root + /nixos/services/immich.nix)
    (root + /nixos/virtualisation/containers/cloudflared.nix)
  ];

  system.stateVersion = "25.11";

  home-manager.sharedModules = [
    {
      home.stateVersion = "25.11";

      version-control-system.user = {
        name = "HectorMRC";
        email = "thehector1593@gmail.com";
      };
    }
  ];
}
