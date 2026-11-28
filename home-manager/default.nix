{
  name,
  lib,
  osConfig,
  ...
}:
{
  programs.home-manager.enable = true;

  home.username = name;
  home.homeDirectory = "/home/${name}";

  home.sessionVariables = lib.mkMerge [
    (lib.mkIf (osConfig.virtualisation.podman.enable) {
      DOCKER_HOST = "unix:///run/user/\${UID}/podman/podman.sock";
    })
    { }
  ];
}
