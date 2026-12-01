{ root, ... }:
{
  imports = [
    ./hardware.nix
    ./caddy.nix
    (root + /profiles/base.nix)
    (root + /profiles/server.nix)
    (root + /nixos/services/netbird.nix)
    (root + /nixos/services/immich.nix)
    (root + /nixos/services/caddy.nix)
    (root + /nixos/virtualisation/cloudflared.nix)
  ];

  system.stateVersion = "25.11";

  cloudflared.originPort = 443;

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
