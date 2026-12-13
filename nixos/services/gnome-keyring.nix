{
  # For storing passwords securely without a full desktop environment.
  services.gnome.gnome-keyring.enable = true;
  # The Home Manager ssh-agent is the only SSH agent.
  services.gnome.gcr-ssh-agent.enable = false;
}
