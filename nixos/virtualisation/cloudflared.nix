{
  config,
  lib,
  root,
  ...
}:
let
  user = "cloudflared";
  uid = 900;
  port = toString config.cloudflared.originPort;
in
{
  options.cloudflared.originPort = lib.mkOption {
    type = lib.types.port;
    description = "Host TCP port of the origin, reachable by the tunnel on 127.0.0.1.";
  };

  config = {
    age.secrets.cloudflare-tunnel-token = {
      file = root + "/secrets/${config.networking.hostName}-cloudflare-tunnel-token.age";
      owner = user;
    };

    users.groups.${user} = { };
    users.users.${user} = {
      inherit uid;
      group = user;
      isSystemUser = true;
      home = "/var/lib/${user}";
      createHome = true;
      autoSubUidGidRange = true;
      linger = true;
    };

    virtualisation.oci-containers.containers.cloudflared = {
      image = "docker.io/cloudflare/cloudflared:2026.11.2@sha256:55c7e3e8d89d5e8d20b75a82f3602cbf98e06db406e73e282073cfdc5a9a3af6";
      podman.user = user;
      environmentFiles = [ config.age.secrets.cloudflare-tunnel-token.path ];
      networks = [ "pasta:-T,${port}" ];
      cmd = [
        "tunnel"
        "--post-quantum"
        "run"
      ];
    };

    # pasta connects as this user and can still reach host addresses it does not copy.
    networking.nftables.tables.cloudflared-egress = {
      family = "inet";
      content = ''
        chain output {
          type filter hook output priority filter; policy accept;
          meta skuid ${toString uid} ip daddr 127.0.0.1 tcp dport ${port} accept
          meta skuid ${toString uid} fib daddr type local drop
        }
      '';
    };
  };
}
