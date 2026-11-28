{
  config,
  lib,
  hosts,
  ...
}:
let
  cfg = config.sshAccess;
  inherit (config.profile) username ip;
  authorizedKeys = lib.catAttrs "userPublicKey" (lib.attrValues hosts);
  lanPrefix = lib.concatStringsSep "." (lib.take 3 (lib.splitString "." ip));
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
        # Root is reserved for Colmena deployments from the LAN.
        PermitRootLogin = if cfg.enable then "prohibit-password" else "no";
        PubkeyAuthentication = true;
        MaxAuthTries = 3;
        AllowUsers = [ username ] ++ lib.optional cfg.enable "root@${lanPrefix}.*";
      };
    };

    users.users = lib.mkIf cfg.enable {
      ${username}.openssh.authorizedKeys.keys = authorizedKeys;
      root.openssh.authorizedKeys.keys = authorizedKeys;
    };
  };
}
