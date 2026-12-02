{ config, ... }:
let
  inherit (config.palette.colors)
    accent
    success
    info
    warning
    error
    surface
    foreground
    ;
in
{
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;

    syntaxHighlighting = {
      enable = true;
      styles = {
        alias = "fg=${success}";
        builtin = "fg=${success}";
        function = "fg=${success}";
        command = "fg=${success}";
        hashed-command = "fg=${success}";
        arg0 = "fg=${success}";
        precommand = "fg=${accent}";
        globbing = "fg=${info},bold";
        reserved-word = "fg=${warning}";
        redirection = "fg=${warning}";
        unknown-token = "fg=${error}";
        path = "fg=${info},underline";
        comment = "fg=${surface}";
        default = "fg=${foreground}";
      };
    };

    history.size = 10000;
    history.ignoreAllDups = true;
    history.path = "$HOME/.zsh_history";

    initContent = ''
      autoload -U colors && colors
      PROMPT='╭─ %F{${success}}%n@%m%f %F{${info}}%~%f
      ╰─ '

      # Keep the two-line prompt at the bottom of a clean window.
      prompt-to-bottom() { print -n "\e[$((LINES - 1));1H" }
      clear() { command clear; prompt-to-bottom }
      clear-screen-bottom() { zle -I; clear }
      zle -N clear-screen clear-screen-bottom
      prompt-to-bottom
    '';
  };
}
