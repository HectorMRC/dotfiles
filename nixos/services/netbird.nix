{ config, root, ... }:
{
  age.secrets.netbird-setup-key.file =
    root + "/secrets/${config.networking.hostName}-netbird-setup-key.age";

  services.netbird.clients.wt0 = {
    bin.suffix = "";

    login = {
      enable = true;
      setupKeyFile = config.age.secrets.netbird-setup-key.path;
    };

    port = 51820;
  };
}
