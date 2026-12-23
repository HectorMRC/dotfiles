{ pkgs, ... }:
let
  rule = ''
    ACTION=="add|change", \
    SUBSYSTEM=="block", \
    ENV{DEVTYPE}=="disk", \
    ATTR{queue/rotational}=="1", \
    RUN+="${pkgs.hdparm}/bin/hdparm -S 120 /dev/%k"
  '';

in
{
  environment.systemPackages = with pkgs; [
    hdparm
  ];

  services.udev = {
    enable = true;
    extraRules = rule;
  };

  systemd.services.trigger-hdd-udev-rules = {
    description = "Trigger udev rules for HDD configuration";
    wantedBy = [ "multi-user.target" ];
    restartTriggers = [ rule ];
    path = [ pkgs.systemd ];

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };

    script = ''
      udevadm control --reload
      udevadm trigger --settle --action=change --subsystem-match=block
    '';

  };
}
