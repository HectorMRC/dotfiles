{
  config,
  root,
  ...
}:
let
  authorizedKeys = [
    (import (root + /keys/admin.nix)).ssh.public
    (import (root + /keys/yubikey.nix)).ssh.public
  ];
in
{
  services.openssh = {
    enable = true;
    authorizedKeysInHomedir = false;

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
