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
