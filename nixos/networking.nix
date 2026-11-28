{ config, ... }:
{
  networking = {
    networkmanager.enable = true;
    hostName = config.profile.hostname;
  };
}
