{
  config,
  lib,
  root,
  ...
}:
let
  nixos = root + /nixos;
  home = root + /home-manager;
in
{
  imports = [
    (nixos + "/bluetooth.nix")
    (nixos + "/fonts.nix")
    (nixos + "/networking/networkmanager.nix")
    (nixos + "/programs/dconf.nix")
    (nixos + "/programs/niri.nix")
    (nixos + "/security/pam.nix")
    (nixos + "/security/polkit.nix")
    (nixos + "/services/fwupd.nix")
    (nixos + "/services/gnome-keyring.nix")
    (nixos + "/services/pipewire.nix")
    (nixos + "/services/removable-media.nix")
    (nixos + "/services/swayosd.nix")
    (nixos + "/wayland.nix")
    {
      users.users.${config.profile.username}.extraGroups = [ "video" ];
    }
  ];

  profile.wallpaper = lib.mkDefault (root + /assets/wallpapers/ancient-greece.jpeg);

  home-manager.sharedModules = [
    (home + "/dconf.nix")
    (home + "/gtk.nix")
    (home + "/niri.nix")
    (home + "/packages/dolphin.nix")
    (home + "/packages/messaging.nix")
    (home + "/portals.nix")
    (home + "/programs/alacritty.nix")
    (home + "/programs/brave.nix")
    (home + "/programs/firefox.nix")
    (home + "/programs/hyprlock.nix")
    (home + "/programs/pi")
    (home + "/programs/rofi.nix")
    (home + "/programs/vscodium.nix")
    (home + "/programs/waybar.nix")
    (home + "/qt.nix")
    (home + "/services/hypridle.nix")
    (home + "/services/mako.nix")
    (home + "/services/ssh-agent.nix")
    (home + "/services/swayosd.nix")
    (home + "/systemd/firmware-updates.nix")
    { sshMultiplexing.enable = true; }
  ];
}
