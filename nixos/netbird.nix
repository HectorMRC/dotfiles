{ config, ... }:
{
  age.secrets.netbird-setup-key.file = ../secrets/${config.networking.hostName}-netbird-setup-key.age;

  services.netbird.clients.wt0 = {
    login = {
      enable = true;
      setupKeyFile = config.age.secrets.netbird-setup-key.path;
    };

    port = 51820;
  };
}
