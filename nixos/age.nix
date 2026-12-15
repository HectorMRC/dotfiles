{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    age
  ];

  age.identityPaths = [ "/var/lib/agenix/key.txt" ];
}
