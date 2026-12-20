{ config, ... }:
{
  networking.networkmanager.enable = true;

  users.users.${config.profile.username}.extraGroups = [ "networkmanager" ];
}
