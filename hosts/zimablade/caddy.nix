{ config, pkgs, ... }:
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
  caddy.cloudflare.enable = true;

  services.caddy.virtualHosts = {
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
}
