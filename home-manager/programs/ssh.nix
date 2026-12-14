{ config, lib, ... }:
{
  options = with lib; {
    knownHosts = mkOption {
      type = types.listOf (
        types.submodule {
          options = {
            username = mkOption {
              type = types.nonEmptyStr;
            };
            hostname = mkOption {
              type = types.nonEmptyStr;
            };
            ip = mkOption {
              type = types.nonEmptyStr;
            };
          };
        }
      );
    };

    sshMultiplexing.enable = mkEnableOption "sharing one SSH connection to each known host between sessions opened within 15 seconds";
  };

  config = {
    programs.ssh = with config; {
      enable = true;
      enableDefaultConfig = false; # default configs are deprecated.
      settings = lib.listToAttrs (
        map (host: {
          name = host.hostname;
          value = {
            hostname = host.ip;
            user = host.username;
            addKeysToAgent = "yes";
            KexAlgorithms = [
              "mlkem768x25519-sha256"
              "sntrup761x25519-sha512"
            ];
          }
          // lib.optionalAttrs sshMultiplexing.enable {
            ControlMaster = "auto";
            ControlPath = "~/.ssh/control-%r@%h:%p";
            ControlPersist = "15s";
          };
        }) knownHosts
      );
    };
  };
}
