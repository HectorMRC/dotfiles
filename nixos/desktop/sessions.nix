{ config, ... }:
let
  inherit (config.desktop) sessions;
in
{
  services.xserver.enable = false;

  services.desktopManager.plasma6.enable = builtins.elem "plasma" sessions;
  programs.niri.enable = builtins.elem "niri" sessions;
}
