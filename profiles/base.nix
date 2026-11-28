{
  config,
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
    (nixos + "/networking/networkmanager.nix")
    (nixos + "/networking/openssh.nix")
    (nixos + "/profile.nix")
    (nixos + "/security/gnome-keyring.nix")
    (nixos + "/security/polkit.nix")
    (nixos + "/system/boot.nix")
    (nixos + "/system/locale.nix")
    (nixos + "/system/nix.nix")
    (nixos + "/system/packages.nix")
    (nixos + "/system/unfree.nix")
    (nixos + "/user.nix")
    (nixos + "/virtualisation/podman.nix")
  ];

  profile.shell = "zsh";

  home-manager.users.${config.profile.username} = { };

  home-manager.sharedModules = [
    (home + "/editors/neovim.nix")
    (home + "/home.nix")
    (home + "/services/podman.nix")
    (home + "/shell/aliases.nix")
    (home + "/shell/direnv.nix")
    (home + "/shell/starship.nix")
    (home + "/shell/tmux.nix")
    (home + "/shell/zsh.nix")
    (home + "/ssh/keygen.nix")
    (home + "/ssh/ssh.nix")
    (home + "/theme/palette.nix")
    (home + "/vcs/git.nix")
    (home + "/vcs/jj.nix")
    (home + "/vcs/options.nix")
    {
      palette.name = "gruvbox";

      version-control-system.extraTools = [ "jj" ];

      knownHosts = builtins.attrValues (
        builtins.mapAttrs (hostname: host: {
          inherit hostname;
          inherit (host) username ip;
        }) hosts
      );
    }
  ];
}
