{
  config,
  lib,
  pkgs,
  root,
  ...
}:
let
  cfg = config.caddy;
in
{
  options.caddy = {
    defaultBind = lib.mkOption {
      type = with lib.types; listOf str;
      default = [ "127.0.0.1" ];
      description = "Addresses for virtual hosts not setting `listenAddresses`; empty means all interfaces.";
    };

    cloudflare.enable = lib.mkEnableOption "the `cloudflare-tls` snippet, issuing TLS certificates through the Cloudflare DNS challenge";
  };

  config = lib.mkMerge [
    {
      services.caddy = {
        enable = true;

        globalConfig = lib.optionalString (cfg.defaultBind != [ ]) ''
          default_bind ${lib.concatStringsSep " " cfg.defaultBind}
        '';
      };
    }

    (lib.mkIf cfg.cloudflare.enable {
      age.secrets.cloudflare-token = {
        file = root + "/secrets/${config.networking.hostName}-cloudflare-token.age";
        owner = config.services.caddy.user;
      };

      services.caddy = {
        package = pkgs.caddy.withPlugins {
          plugins = [
            "github.com/caddy-dns/cloudflare@v0.2.4"
          ];

          hash = "sha256-QSiwKqKvSxhksWBF4/MlBOpyXba5xOQ2sRwA0R7399E=";
        };

        environmentFile = config.age.secrets.cloudflare-token.path;

        # The LAN router intercepts DNS, see docs/caddy-dns-challenge.md.
        extraConfig = ''
          (cloudflare-tls) {
            tls {
              dns cloudflare {env.CLOUDFLARE_API_TOKEN}
              propagation_timeout -1
              propagation_delay 30s
            }
          }
        '';
      };
    })
  ];
}
