{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    hdparm
  ];

  services.udev.extraRules = ''
    ACTION=="add|change", \
    SUBSYSTEM=="block", \
    ENV{DEVTYPE}=="disk", \
    KERNEL=="sd*", \
    ATTR{queue/rotational}=="1", \
    RUN+="${pkgs.hdparm}/bin/hdparm -S 120 /dev/%k"
  '';
}
