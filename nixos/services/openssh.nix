{
  config,
  lib,
  hosts,
  ...
}:
let
  authorizedKeys = lib.catAttrs "userPublicKey" (
    lib.attrValues (lib.removeAttrs hosts [ config.profile.hostname ])
  );
in
{
  services.openssh = {
    enable = true;

    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      # Root is reserved for Colmena deployments.
      PermitRootLogin = "prohibit-password";
      KexAlgorithms = [
        "mlkem768x25519-sha256"
        "sntrup761x25519-sha512"
      ];
    };
  };

  users.users = {
    ${config.profile.username}.openssh.authorizedKeys.keys = authorizedKeys;
    root.openssh.authorizedKeys.keys = authorizedKeys;
  };
}
