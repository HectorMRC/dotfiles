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
    foreground-disabled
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

    history = {
      size = 10000;
      ignoreAllDups = true;
      path = "$HOME/.zsh_history";
    };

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

      # Collapse submitted prompts into a minimal one.
      zle-line-init() {
        emulate -L zsh
        [[ $CONTEXT == start ]] || return 0
        while true; do
          zle .recursive-edit
          local -i ret=$?
          # Ctrl+D on an empty line exits the shell.
          [[ $ret == 0 && $KEYS == $'\4' ]] || break
          [[ -o ignore_eof ]] || exit 0
        done
        local saved_prompt=$PROMPT saved_rprompt=$RPROMPT
        PROMPT=$'\n'" %F{${foreground-disabled}}%n''${SSH_CLIENT:+@%m} › %(4~|…/%3~|%~)%f"$'\n %F{${foreground}}\uf4b5%f '
        RPROMPT=""
        zle .reset-prompt
        PROMPT=$saved_prompt
        RPROMPT=$saved_rprompt
        if (( ret )); then zle .send-break; else zle .accept-line; fi
        return ret
      }
      zle -N zle-line-init
    '';
  };
}
