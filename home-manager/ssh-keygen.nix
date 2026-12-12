{ lib, pkgs, ... }:
let
  ensure-ssh-key = pkgs.writeShellApplication {
    name = "ensure-ssh-key";
    runtimeInputs = with pkgs; [
      coreutils
      gnugrep
      gnused
      openssh
      util-linux
    ];
    text = ''
      [[ -t 0 && -t 1 ]] || exit 0

      ssh_dir="$HOME/.ssh"
      key_file="$ssh_dir/id_ed25519"

      is_encrypted() {
        # The kdfname field of a passphrase-protected key is bcrypt.
        sed '1d;$d' "$key_file" | base64 --decode | grep --text --count bcrypt >/dev/null
      }

      install -d -m 700 "$ssh_dir"
      exec 9>"$ssh_dir/.id_ed25519.lock"
      flock --nonblock 9 || exit 0

      if [[ ! -f "$key_file" ]]; then
        echo "Generating $key_file, protect it with a passphrase."
        ssh-keygen -t ed25519 -a 100 -f "$key_file"
      fi

      until is_encrypted; do
        echo "$key_file has no passphrase, set one."
        ssh-keygen -p -a 100 -f "$key_file"
      done
    '';
  };
in
{
  programs.zsh.initContent = lib.mkBefore (lib.getExe ensure-ssh-key);
  programs.bash.initExtra = lib.mkBefore (lib.getExe ensure-ssh-key);
}
