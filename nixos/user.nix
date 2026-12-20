{ config, pkgs, ... }:
{
  config = with config.profile; {
    programs.${shell}.enable = true;

    users.users.${username} = {
      isNormalUser = true;
      uid = 1000;
      shell = pkgs.${shell};
      extraGroups = [
        "wheel"
      ];
    };
  };
}
