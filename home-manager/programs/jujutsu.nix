{ config, ... }:
{
  programs.jujutsu = with config.version-control-system; {
    enable = builtins.elem "jj" extraTools;
    settings = {
      "$schema" = "https://jj-vcs.github.io/jj/latest/config-schema.json";

      inherit user;

      ui.editor = "nvim";
      ui.default-command = "log";

      templates.git_push_bookmark = ''"${config.home.username}/push-" ++ change_id.short()'';

      revset-aliases = {
        "closest_bookmark(to)" = "heads(::to & bookmarks())";
      };

      aliases = {
        a = [ "abandon" ];
        d = [ "describe" ];
        dff = [
          "diff"
          "-r"
        ];
        e = [
          "edit"
          "--ignore-immutable"
        ];
        f = [
          "git"
          "fetch"
          "--all-remotes"
        ];
        gf = [
          "git"
          "fetch"
        ];
        gp = [
          "git"
          "push"
        ];
        mm = [
          "b"
          "m"
          "main"
        ];
        mb = [
          "bookmark"
          "move"
          "--from"
          "closest_bookmark(@-)"
        ];
        n = [ "new" ];
        sq = [
          "squash"
          "-u"
        ];
      };
    };
  };
}
