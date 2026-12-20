{ config, pkgs, ... }:
{
  config = with config.profile; {
    programs.${shell}.enable = true;

    users.users.${username} = {
      isNormalUser = true;
      shell = pkgs.${shell};
      extraGroups = [
        "video"
        "wheel"
      ];
    };
  };
}
