{ config, ... }:
{
  networking = {
    hostName = config.profile.hostname;
    nftables.enable = true;
  };
}
