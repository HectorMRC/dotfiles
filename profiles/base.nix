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
    (nixos + "/boot.nix")
    (nixos + "/gnome-keyring.nix")
    (nixos + "/locale.nix")
    (nixos + "/network.nix")
    (nixos + "/nix.nix")
    (nixos + "/openssh.nix")
    (nixos + "/packages.nix")
    (nixos + "/polkit.nix")
    (nixos + "/profile.nix")
    (nixos + "/user.nix")
    (nixos + "/virtualisation.nix")
  ];

  profile.shell = "zsh";

  home-manager.users.${config.profile.username} = { };

  home-manager.sharedModules = [
    home
    (home + "/activation.nix")
    (home + "/direnv.nix")
    (home + "/neovim.nix")
    (home + "/palette.nix")
    (home + "/ssh.nix")
    (home + "/tmux.nix")
    (home + "/vcs.nix")
    (home + "/zsh.nix")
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
