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
    };
  };

  users.users = {
    ${config.profile.username}.openssh.authorizedKeys.keys = authorizedKeys;
    root.openssh.authorizedKeys.keys = authorizedKeys;
  };
}
