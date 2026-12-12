{
  config,
  lib,
  root,
  hosts,
  ...
}:
let
  nixos = root + /nixos;
  home = root + /home-manager;
in
{
  imports = [
    (nixos + "/age-keygen.nix")
    (nixos + "/boot.nix")
    (nixos + "/i18n.nix")
    (nixos + "/networking.nix")
    (nixos + "/nix.nix")
    (nixos + "/packages.nix")
    (nixos + "/profile.nix")
    (nixos + "/security/polkit.nix")
    (nixos + "/services/gnome-keyring.nix")
    (nixos + "/services/openssh.nix")
    (nixos + "/unfree.nix")
    (nixos + "/user.nix")
    (nixos + "/virtualisation/podman.nix")
  ];

  profile.shell = "zsh";

  home-manager.users.${config.profile.username} = { };

  home-manager.sharedModules = [
    (home + "/aliases.nix")
    (home + "/home.nix")
    (home + "/palette.nix")
    (home + "/podman.nix")
    (home + "/programs/bash.nix")
    (home + "/programs/direnv.nix")
    (home + "/programs/git.nix")
    (home + "/programs/jujutsu.nix")
    (home + "/programs/neovim.nix")
    (home + "/programs/ssh.nix")
    (home + "/programs/starship.nix")
    (home + "/programs/tmux.nix")
    (home + "/programs/zsh.nix")
    (home + "/ssh-keygen.nix")
    (home + "/sudo.nix")
    (home + "/vcs.nix")
    {
      palette.name = "gruvbox";

      version-control-system.extraTools = [ "jj" ];

      knownHosts = builtins.attrValues (
        builtins.mapAttrs (hostname: host: {
          inherit hostname;
          inherit (host) username ip;
        }) (lib.removeAttrs hosts [ config.profile.hostname ])
      );
    }
  ];
}
