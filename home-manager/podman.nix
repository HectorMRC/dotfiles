{ lib, osConfig, ... }:
{
  home.sessionVariables = lib.mkIf osConfig.virtualisation.podman.enable {
    DOCKER_HOST = "unix:///run/user/\${UID}/podman/podman.sock";
  };
}
