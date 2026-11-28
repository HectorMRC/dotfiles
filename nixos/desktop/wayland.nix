{
  services.xserver.enable = false;

  # Required by GTK apps.
  programs.dconf.enable = true;

  environment.sessionVariables = {
    # Force Electron apps to use the Wayland backend natively.
    NIXOS_OZONE_WL = "1";
  };

  security.rtkit.enable = true;
}
