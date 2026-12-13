{ pkgs, ... }:
{
  # PIV smart card access, used by age-plugin-yubikey.
  services.pcscd.enable = true;

  environment.systemPackages = with pkgs; [
    age-plugin-yubikey
    yubikey-manager
  ];
}
