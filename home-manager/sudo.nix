let
  bell = builtins.fromJSON ''"\u0007"'';
in
{
  home.sessionVariables.SUDO_PROMPT = "${bell}[sudo] password for %p: ";
}
