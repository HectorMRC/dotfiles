{ config, ... }:
let
  cfg = config.services.immich;
in
{
  services.immich = {
    enable = true;
    host = "127.0.0.1";
    mediaLocation = "/srv/storage/immich";
  };

  systemd.tmpfiles.rules = [
    "d ${cfg.mediaLocation} 0700 ${cfg.user} ${cfg.group} -"
  ];

  systemd.services.immich-server = {
    unitConfig.RequiresMountsFor = [ cfg.mediaLocation ];
  };
}
