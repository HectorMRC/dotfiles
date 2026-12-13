{
  config,
  lib,
  pkgs,
  root,
  ...
}:
let
  sshKeyFile = "${config.home.homeDirectory}/.ssh/id_ed25519_sk";
  yubikey = import (root + /keys/yubikey.nix);
  sshPublicKey = yubikey.ssh.public;
in
{
  home.file.".ssh/id_ed25519_sk.pub".text = sshPublicKey;
  home.activation.verifyYubikeySshKey = lib.hm.dag.entryAfter [ "reloadSystemd" ] ''
    got=$(${pkgs.openssh}/bin/ssh-keygen -y -P "" -f ${lib.escapeShellArg sshKeyFile})
    want=${lib.escapeShellArg sshPublicKey}

    [[ "$(echo "$got" | cut -d' ' -f1-2)" == "$(echo "$want" | cut -d' ' -f1-2)" ]] || {
      echo "ERROR: YubiKey SSH public key mismatch" >&2
      exit 1
    }
  '';

  xdg.configFile."age/yubikey.txt".text = yubikey.age.identity;

  programs.git.signing = {
    format = "ssh";
    key = sshKeyFile;
    signByDefault = false;
    allowedSigners = "${config.version-control-system.user.email} ${sshPublicKey}";
  };

  programs.jujutsu.settings.signing = {
    behavior = "drop";
    backend = "ssh";
    key = sshKeyFile;
    backends.ssh.allowed-signers = config.programs.git.iniContent.gpg.ssh.allowedSignersFile;
  };
}
