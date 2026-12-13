{
  lib,
  osConfig,
  pkgs,
  ...
}:
{
  services.ssh-agent = {
    enable = true;

    askpassword = lib.mkIf osConfig.programs.niri.enable {
      enable = true;
      program = lib.getExe pkgs.kdePackages.ksshaskpass;
    };
  };
}
