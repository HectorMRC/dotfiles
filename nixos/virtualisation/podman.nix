{ config, lib, ... }:
let
  rootfulContainers = lib.attrNames (
    lib.filterAttrs (
      _: container: container.podman.user == "root"
    ) config.virtualisation.oci-containers.containers
  );
in
{
  virtualisation = {
    podman = {
      enable = true;
      dockerCompat = true;
      dns.openFirewall = false;
    };

    oci-containers.backend = "podman";
  };

  # Rootful API, rootless users get their own via systemd.user.sockets.podman.
  systemd.sockets.podman = {
    enable = false;
    # Drops the sockets.target link to the masked unit.
    wantedBy = lib.mkForce [ ];
  };
  systemd.services.podman.enable = false;

  assertions = [
    {
      assertion = rootfulContainers == [ ];
      message = "Podman containers must set podman.user to a non-root user: ${lib.concatStringsSep ", " rootfulContainers}";
    }
  ];
}
