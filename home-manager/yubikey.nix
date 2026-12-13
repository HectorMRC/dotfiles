{ config, root, ... }:
let
  sshKeyFile = "${config.home.homeDirectory}/.ssh/id_ed25519_sk";
in
{
  programs.git.signing = {
    format = "ssh";
    key = sshKeyFile;
    signByDefault = false;
    allowedSigners = "${config.version-control-system.user.email} ${
      (import (root + /keys/yubikey.nix)).ssh
    }";
  };

  programs.jujutsu.settings.signing = {
    behavior = "drop";
    backend = "ssh";
    key = sshKeyFile;
    backends.ssh.allowed-signers = config.programs.git.iniContent.gpg.ssh.allowedSignersFile;
  };
}
