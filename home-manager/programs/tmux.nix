{ config, ... }:
let
  inherit (config.palette.colors)
    accent
    surface
    border
    foreground
    foreground-muted
    sunken
    warning
    info
    ;
in
{
  programs.tmux = {
    enable = true;

    terminal = "tmux-256color";
    extraConfig = ''
      setw -g mouse on

      set -ga terminal-overrides ",alacritty:RGB"

      bind c new-window -c "#{pane_current_path}"
      bind '"' split-window -v -c "#{pane_current_path}"
      bind % split-window -h -c "#{pane_current_path}"

      set -g status 2
      run 'tmux set -gu status-format; tmux set -g status-format[1] "$(tmux show -gv status-format[0])"; tmux set -g status-format[0] ""'
      set -g status-style "bg=default"
      set -g status-left ""
      set -g status-right ""

      set -g window-status-separator " "
      set -g window-status-style "none"
      set -g window-status-current-style "none"
      set -g window-status-last-style "none"
      set -g window-status-format "#[bg=default,fg=${border}]\uE0B6#[bg=${border},fg=${foreground}]#I#[bg=${surface},fg=${border}]\uE0B4#[fg=${foreground-muted}] #W#[bg=default,fg=${surface}]\uE0B4#[default]"
      set -g window-status-current-format "#[bg=default,fg=${accent}]\uE0B6#[bg=${accent},fg=${sunken},bold]#I#[bg=${surface},fg=${accent},nobold]\uE0B4#[fg=${foreground}] #W#[bg=default,fg=${surface}]\uE0B4#[default]"

      set -g extended-keys on
      set -g extended-keys-format csi-u
    '';
  };
}
