{
  config,
  pkgs,
  root,
  ...
}:
let
  inherit (config.profile) username;
  user = config.users.users.${username};
  sshDir = "${user.home}/.ssh";
in
{
  # PIV smart card access, used by age-plugin-yubikey.
  services.pcscd.enable = true;

  environment.systemPackages = with pkgs; [
    age-plugin-yubikey
    yubikey-manager
  ];

  # Otherwise agenix creates the directory owned by root.
  system.activationScripts = {
    userSshDir = {
      deps = [ "users" ];
      text = ''
        install -d -m 700 -o ${username} -g ${user.group} "${sshDir}"
      '';
    };

    agenixInstall.deps = [ "userSshDir" ];
  };

  age.secrets.yubikey-ssh-handle = {
    file = root + /secrets/yubikey-ssh-handle.age;
    path = "${sshDir}/id_ed25519_sk";
    owner = username;
    mode = "600";
  };
}
