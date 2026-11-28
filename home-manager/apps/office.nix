{ pkgs, ... }:
{
  home.packages = with pkgs; [
    inkscape
    libreoffice
    obsidian
  ];
}
