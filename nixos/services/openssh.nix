{
  config,
  lib,
  hosts,
  ...
}:
let
  cfg = config.sshAccess;
  authorizedKeys = lib.catAttrs "userPublicKey" (lib.attrValues hosts);
in
{
  options.sshAccess.enable = lib.mkEnableOption "SSH access from the other hosts";

  config = {
    # Kept enabled everywhere: agenix decrypts secrets with its host keys.
    services.openssh = {
      enable = true;
      openFirewall = cfg.enable;

      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        # Root is reserved for Colmena deployments.
        PermitRootLogin = if cfg.enable then "prohibit-password" else "no";
      };
    };

    users.users = lib.mkIf cfg.enable {
      ${config.profile.username}.openssh.authorizedKeys.keys = authorizedKeys;
      root.openssh.authorizedKeys.keys = authorizedKeys;
    };
  };
}
