{ lib, ... }:
{
  options.desktop = with lib; {
    wallpaper = mkOption {
      type = types.nullOr types.path;
      description = "Path to the desktop background image.";
      default = null;
    };

    displayManager = mkOption {
      type = types.enum [
        "greetd"
        "ly"
        "sddm"
        "none"
      ];
      default = "none";
    };

    sessions = mkOption {
      type = types.nonEmptyListOf (
        types.enum [
          "niri"
          "plasma"
        ]
      );
      default = [ "niri" ];
    };
  };
}
