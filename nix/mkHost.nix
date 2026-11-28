# Builds a Colmena node from a per-device description.

{ root }:
{
  hostname,
  username,
  ip,
  lanInterface ? null,
  tags,
  knownHosts,
  vcsUser,
  desktop ? {
    wallpaper = root + /assets/wallpapers/ancient-greece.jpeg;
  },
  ...
}:
let
  nixos = root + /nixos;
  home = root + /home-manager;
  hardware = root + /hardware-configuration;

  knownTags = [
    "home"
    "work"
    "laptop"
    "server"
  ];

  unknownTags = builtins.filter (t: !builtins.elem t knownTags) tags;

  whenTags = import (root + /nix/whenAll.nix) tags;
in
assert unknownTags == [ ] || throw "mkHost: unknown tags ${toString unknownTags}";
{
  deployment = {
    inherit tags;
    targetHost = hostname;
    allowLocalDeployment = true;
  };

  imports = [
    (hardware + "/${hostname}.nix")

    (nixos + "/boot.nix")
    (nixos + "/gnome-keyring.nix")
    (nixos + "/locale.nix")
    (nixos + "/netbird.nix")
    (nixos + "/network.nix")
    (nixos + "/nix.nix")
    (nixos + "/openssh.nix")
    (nixos + "/packages.nix")
    (nixos + "/polkit.nix")
    (nixos + "/user.nix")
    (nixos + "/virtualisation.nix")
  ]
  ++
    whenTags
      [ "laptop" ]
      [
        (nixos + "/bluetooth.nix")
        (nixos + "/desktop")
        (nixos + "/fwupd.nix")
        (nixos + "/logind.nix")
        (nixos + "/pam.nix")
        (nixos + "/pipewire.nix")
        (nixos + "/removable-media.nix")
      ]
  ++
    whenTags
      [ "server" ]
      [
        (nixos + "/comin.nix")
        (nixos + "/hdd-power.nix")
      ]
  ++
    whenTags
      [ "home" "server" ]
      [
        (nixos + "/containers/cloudflared.nix")
        (nixos + "/immich.nix")
      ];

  profile = {
    inherit
      hostname
      username
      ip
      lanInterface
      ;
    shell = "zsh";
  };

  home-manager.users.${username} = {
    imports = [
      home
      (home + "/activation.nix")
      (home + "/direnv.nix")
      (home + "/neovim.nix")
      (home + "/palette.nix")
      (home + "/ssh.nix")
      (home + "/tmux.nix")
      (home + "/vcs.nix")
      (home + "/zsh.nix")
    ]
    ++
      whenTags
        [ "laptop" ]
        [
          (home + "/opencode.nix")
          (home + "/pi.nix")
          (home + "/desktop")
          (home + "/desktop/alacritty.nix")
          (home + "/desktop/battery.nix")
          (home + "/desktop/brave.nix")
          (home + "/desktop/dolphin.nix")
          (home + "/desktop/firefox.nix")
          (home + "/desktop/firmware-updates.nix")
          (home + "/desktop/hypridle.nix")
          (home + "/desktop/hyprlock.nix")
          (home + "/desktop/niri.nix")
          (home + "/desktop/notify.nix")
          (home + "/desktop/rofi.nix")
          (home + "/desktop/swayosd.nix")
          (home + "/desktop/vscodium.nix")
          (home + "/desktop/waybar.nix")
        ]
    ++ whenTags [ "work" ] [ (home + "/gh.nix") ]
    ++
      whenTags
        [ "home" "laptop" ]
        [
          (home + "/latex.nix")
          (home + "/proton-drive.nix")
        ];

    palette.name = "gruvbox";

    knownHosts = builtins.attrValues (
      builtins.mapAttrs (hostname: host: {
        inherit hostname;
        inherit (host) username ip;
      }) knownHosts
    );

    version-control-system = {
      user = vcsUser;
      extraTools = [ "jj" ];
    };
  };
}
// whenTags [ "laptop" ] { inherit desktop; }
