{ config, ... }:
{
  programs.git = {
    enable = true;
    settings = {
      inherit (config.version-control-system) user;
    };
  };
}
