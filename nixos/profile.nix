{ lib, ... }:
{
  options.profile = with lib; {
    username = mkOption {
      type = types.nonEmptyStr;
    };
    shell = mkOption {
      type = types.enum [
        "bash"
        "zsh"
      ];
      default = "bash";
    };
    hostname = mkOption {
      type = types.nonEmptyStr;
    };
    ip = mkOption {
      type = types.nonEmptyStr;
      description = "Static LAN IPv4 address of the host.";
    };
    lanInterface = mkOption {
      type = types.nullOr types.nonEmptyStr;
      default = null;
      description = "Network interface connected to the home LAN.";
    };
    wallpaper = mkOption {
      type = types.nullOr types.path;
      default = null;
      description = "Path to the desktop background image.";
    };
  };
}
