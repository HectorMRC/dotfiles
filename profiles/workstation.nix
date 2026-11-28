{ lib, root, ... }:
let
  nixos = root + /nixos;
  home = root + /home-manager;
in
{
  imports = [
    (nixos + "/desktop")
    (nixos + "/desktop/sessions/niri.nix")
    (nixos + "/hardware/bluetooth.nix")
    (nixos + "/hardware/fwupd.nix")
    (nixos + "/security/pam.nix")
    (nixos + "/services/pipewire.nix")
    (nixos + "/services/removable-media.nix")
  ];

  desktop.wallpaper = lib.mkDefault (root + /assets/wallpapers/ancient-greece.jpeg);

  home-manager.sharedModules = [
    (home + "/ai/opencode.nix")
    (home + "/ai/pi")
    (home + "/apps/alacritty.nix")
    (home + "/apps/brave.nix")
    (home + "/apps/dolphin.nix")
    (home + "/apps/firefox.nix")
    (home + "/apps/messaging.nix")
    (home + "/desktop/dconf.nix")
    (home + "/desktop/firmware-updates.nix")
    (home + "/desktop/hypridle.nix")
    (home + "/desktop/hyprlock.nix")
    (home + "/desktop/niri.nix")
    (home + "/desktop/notify.nix")
    (home + "/desktop/portals.nix")
    (home + "/desktop/rofi.nix")
    (home + "/desktop/swayosd.nix")
    (home + "/desktop/waybar.nix")
    (home + "/editors/vscodium.nix")
    (home + "/theme/gtk.nix")
    (home + "/theme/qt.nix")
  ];
}
