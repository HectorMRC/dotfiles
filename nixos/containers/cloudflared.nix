{ config, ... }:
{
  age.secrets.cloudflare-tunnel-token.file = ../../secrets/${config.networking.hostName}-cloudflare-tunnel-token.age;

  virtualisation.oci-containers.containers.cloudflared = {
    image = "docker.io/cloudflare/cloudflared:latest";

    autoStart = true;

    environmentFiles = [
      config.age.secrets.cloudflare-tunnel-token.path
    ];

    cmd = [
      "tunnel"
      "--no-autoupdate"
      "run"
    ];
  };
}
