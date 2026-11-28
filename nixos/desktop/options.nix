{ lib, ... }:
{
  options.desktop.wallpaper = lib.mkOption {
    type = lib.types.nullOr lib.types.path;
    description = "Path to the desktop background image.";
    default = null;
  };
}
