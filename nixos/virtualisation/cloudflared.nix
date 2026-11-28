{ config, root, ... }:
{
  age.secrets.cloudflare-tunnel-token.file =
    root + "/secrets/${config.networking.hostName}-cloudflare-tunnel-token.age";

  virtualisation.oci-containers.containers.cloudflared = {
    image = "docker.io/cloudflare/cloudflared:latest";

    autoStart = true;

    environmentFiles = [
      config.age.secrets.cloudflare-tunnel-token.path
    ];

    extraOptions = [ "--network=host" ];

    cmd = [
      "tunnel"
      "--no-autoupdate"
      "run"
    ];
  };
}
