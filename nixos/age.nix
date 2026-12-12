{ lib, pkgs, ... }:
let
  keyFile = "/var/lib/agenix/key.txt";
in
{
  environment.systemPackages = with pkgs; [
    age
  ];

  system.activationScripts = {
    generateAgeKey.text = ''
      if [[ ! -f "${keyFile}" ]]; then
        mkdir -p -m 700 "${dirOf keyFile}"
        ${lib.getExe' pkgs.age "age-keygen"} -pq -o "${keyFile}"
      fi
    '';

    agenixInstall.deps = [ "generateAgeKey" ];
  };

  age.identityPaths = [
    keyFile
    "/etc/ssh/ssh_host_ed25519_key"
  ];
}
