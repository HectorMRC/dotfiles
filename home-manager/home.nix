{ name, ... }:
{
  programs.home-manager.enable = true;

  home.username = name;
  home.homeDirectory = "/home/${name}";
}
