{ config, ... }:
{
  networking = {
    networkmanager.enable = true;
    hostName = config.profile.hostname;
    nftables.enable = true;
  };
}
