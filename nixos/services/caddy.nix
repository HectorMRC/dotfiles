{
  config,
  pkgs,
  root,
  ...
}:
let
  placeholder = pkgs.writeTextDir "index.html" ''
    <!doctype html>
    <html lang="en">
      <head>
        <meta charset="utf-8">
        <title>alvidir</title>
      </head>
      <body>
        <h1>alvidir</h1>
        <p>Coming soon.</p>
      </body>
    </html>
  '';
in
{
  age.secrets.cloudflare-token = {
    file = root + "/secrets/${config.networking.hostName}-cloudflare-token.age";
    owner = config.services.caddy.user;
  };

  services.caddy = {
    enable = true;

    package = pkgs.caddy.withPlugins {
      plugins = [
        "github.com/caddy-dns/cloudflare@v0.2.4"
      ];

      hash = "sha256-QSiwKqKvSxhksWBF4/MlBOpyXba5xOQ2sRwA0R7399E=";
    };

    environmentFile = config.age.secrets.cloudflare-token.path;

    globalConfig = ''
      default_bind 127.0.0.1
    '';

    # The LAN router intercepts DNS, so Caddy cannot see its own challenge records.
    extraConfig = ''
      (cloudflare-tls) {
        tls {
          dns cloudflare {env.CLOUDFLARE_API_TOKEN}
          propagation_timeout -1
          propagation_delay 30s
        }
      }
    '';

    virtualHosts = {
      "alvidir.com".extraConfig = ''
        import cloudflare-tls
        root * ${placeholder}
        file_server
      '';

      "immich.alvidir.com".extraConfig = ''
        import cloudflare-tls
        reverse_proxy 127.0.0.1:${toString config.services.immich.port}
      '';
    };
  };
}
