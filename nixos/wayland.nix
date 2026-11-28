{
  environment.sessionVariables = {
    # Force Electron apps to use the Wayland backend natively.
    NIXOS_OZONE_WL = "1";
  };
}
