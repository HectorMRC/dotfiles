{
  config,
  lib,
  root,
  ...
}:
let
  cfg = config.cloudflared;
  user = "cloudflared";
  uid = 900;
  ports = lib.concatMapStringsSep ", " toString cfg.upstreamPorts;
in
{
  options.cloudflared.upstreamPorts = lib.mkOption {
    type = with lib.types; listOf port;
    default = [ ];
    description = "Host TCP ports the tunnel may reach on 127.0.0.1.";
  };

  config = {
    age.secrets.cloudflare-tunnel-token = {
      file = root + "/secrets/${config.networking.hostName}-cloudflare-tunnel-token.age";
      owner = user;
    };

    users.groups.${user}.gid = uid;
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

      autoStart = true;

      podman.user = user;

      environmentFiles = [
        config.age.secrets.cloudflare-tunnel-token.path
      ];

      networks = [
        (lib.concatStringsSep "," (
          [ "pasta:--map-guest-addr,none" ] ++ map (port: "-T,${toString port}") cfg.upstreamPorts
        ))
      ];

      capabilities.ALL = false;

      extraOptions = [
        "--read-only"
        "--security-opt=no-new-privileges"
      ];

      cmd = [
        "tunnel"
        "--no-autoupdate"
        "run"
      ];
    };

    networking.nftables = {
      enable = true;

      # pasta still lets the container reach host addresses it does not copy, such as the netbird one.
      tables.cloudflared-egress = {
        family = "inet";
        content = ''
          chain output {
            # Check outgoing packets, allowing anything not matched below.
            type filter hook output priority filter; policy accept;
            ${lib.optionalString (cfg.upstreamPorts != [ ]) ''
              # Let cloudflared reach the upstream ports on IPv4 loopback.
              meta skuid ${toString uid} ip daddr 127.0.0.1 tcp dport { ${ports} } accept
            ''}
            # Block cloudflared from any other address of this host.
            meta skuid ${toString uid} fib daddr type local drop
          }
        '';
      };
    };
  };
}
