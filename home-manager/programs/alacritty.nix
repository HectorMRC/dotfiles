{ config, pkgs, ... }:
let
  colors = config.palette.colors;

  # Shared by normal and bright, as base24 falls back base12-base17 to base08-base0E.
  hues = {
    red = colors.error;
    green = colors.success;
    yellow = colors.warning;
    blue = colors.info;
    magenta = colors.accent;
    cyan = colors.info;
  };
in
{
  # Enable alacritty terminal.
  programs.alacritty = {
    enable = true;
    settings = {
      # Execute tmux on startup.
      terminal.shell.program = "tmux";

      font = {
        size = 12.0;
        normal = {
          family = "JetBrainsMonoNLNerdFont";
          style = "Regular";
        };
        italic = {
          style = "Italic";
        };
        bold = {
          style = "ExtraBold";
        };
        bold_italic = {
          style = "ExtraBoldItalic";
        };
      };
      window = {
        padding = {
          x = 4;
          y = 2;
        };
      };
      colors = {
        primary = {
          background = colors.background;
          foreground = colors.foreground;
          dim_foreground = colors.foreground-muted;
        };

        normal = hues // {
          black = colors.background;
          white = colors.foreground-muted;
        };

        bright = hues // {
          black = colors.border;
          white = colors.foreground;
        };

        # base24 extended colors: base09, base01, base04, base06.
        indexed_colors = [
          {
            index = 16;
            color = colors.primary;
          }
          {
            index = 18;
            color = colors.surface;
          }
          {
            index = 20;
            color = colors.foreground-disabled;
          }
          {
            index = 21;
            color = colors.secondary;
          }
        ];
      };
    };
  };

  home.packages = with pkgs; [
    fastfetch
    tmux
  ];
}
