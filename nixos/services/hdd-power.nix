{ pkgs, ... }:
let
  rule = ''
    ACTION=="add|change", \
    SUBSYSTEM=="block", \
    ENV{DEVTYPE}=="disk", \
    KERNEL=="sd*", \
    ATTR{queue/rotational}=="1", \
    RUN+="${pkgs.hdparm}/bin/hdparm -S 120 /dev/%k"
  '';
in
{
  environment.systemPackages = [ pkgs.hdparm ];

  services.udev.extraRules = rule;

  systemd.services.hdd-spindown = {
    description = "Apply HDD udev rules to connected disks";
    wantedBy = [ "multi-user.target" ];
    restartTriggers = [ rule ];
    path = [ pkgs.systemd ];

    script = ''
      start=$(date +%s)
      udevadm control --reload
      udevadm trigger --settle --action=change --subsystem-match=block --sysname-match='sd*'

      if errors=$(journalctl -u systemd-udevd.service --since "@$start" -o cat --no-pager | grep 'hdparm.*failed'); then
        echo "$errors" >&2
        exit 1
      fi
    '';

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
  };
}
