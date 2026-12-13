{ config, ... }:
let
  inherit (config.palette.colors)
    primary
    accent
    surface
    border
    foreground
    foreground-muted
    sunken
    warning
    info
    ;

  # `##` escapes `#` inside a format conditional.
  onBell = ringing: normal: "#{?window_bell_flag,#${ringing},#${normal}}";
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

      set -g status-style "bg=default"
      set -g status-left ""
      set -g status-right ""

      set -g window-status-separator " "
      set -g window-status-style "none"
      set -g window-status-current-style "none"
      set -g window-status-last-style "none"
      set -g window-status-bell-style "none"
      set -g window-status-format "#[bg=default,fg=${onBell primary border}]\uE0B6#[bg=${onBell primary border},fg=${onBell sunken foreground}]#I#[bg=${surface},fg=${onBell primary border}]\uE0B4#[fg=${foreground-muted}] #W#[bg=default,fg=${surface}]\uE0B4#[default]"
      set -g window-status-current-format "#[bg=default,fg=${onBell primary accent}]\uE0B6#[bg=${onBell primary accent},fg=${sunken},bold]#I#[bg=${surface},fg=${onBell primary accent},nobold]\uE0B4#[fg=${foreground}] #W#[bg=default,fg=${surface}]\uE0B4#[default]"

      set -g extended-keys on
      set -g extended-keys-format csi-u
    '';
  };
}
