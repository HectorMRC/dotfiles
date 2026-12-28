{ lib, pkgs, ... }:
{
  systemd.services.hd-idle = {
    description = "Spin down idle hard disks";
    wantedBy = [ "multi-user.target" ];

    serviceConfig = {
      ExecStart = "${lib.getExe pkgs.hd-idle} -i 600";
      Restart = "on-failure";
    };
  };
}
