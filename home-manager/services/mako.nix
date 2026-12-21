{ pkgs, config, ... }:
let
  inherit (config.palette.colors) info;
  inherit (config.palette.colors) warning;
  inherit (config.palette.colors) background;
  inherit (config.palette.colors) surface;
  inherit (config.palette.colors) foreground;
in
{
  home.packages = with pkgs; [
    libnotify
    mako
  ];

  services.mako = {
    enable = true;

    settings = {
      anchor = "top-right";
      default-timeout = 10000; # notifications stay for 10 seconds
      border-radius = 4; # same as Niri
      text-color = background;
      border-color = info;
      background-color = info;
    };

    extraConfig = ''
      [urgency=low]
      text-color=${foreground}
      border-color=${surface}
      background-color=${surface}

      [urgency=normal]
      text-color=${background}
      border-color=${info}
      background-color=${info}

      [urgency=critical]
      text-color=${background}
      border-color=${warning}
      background-color=${warning}

      [mode=do-not-disturb]
      invisible=1
    '';
  };
}
