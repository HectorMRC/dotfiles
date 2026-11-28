{ lib, root, ... }:
let
  nixos = root + /nixos;
  home = root + /home-manager;
in
{
  imports = [
    (nixos + "/desktop")
    (nixos + "/hardware/bluetooth.nix")
    (nixos + "/hardware/fwupd.nix")
    (nixos + "/security/pam.nix")
    (nixos + "/services/pipewire.nix")
    (nixos + "/services/removable-media.nix")
  ];

  desktop.wallpaper = lib.mkDefault (root + /assets/wallpapers/ancient-greece.jpeg);

  home-manager.sharedModules = [
    (home + "/opencode.nix")
    (home + "/pi")
    (home + "/desktop")
    (home + "/desktop/alacritty.nix")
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
  ];
}
