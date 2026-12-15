# Secrets

Encrypted with [agenix](https://github.com/ryantm/agenix) to post-quantum age keys.
`agenix-rules.nix` lists the public keys allowed to decrypt each file.

## Setup

On the new host:

- Generate its key:

  ```sh
  sudo mkdir -p /var/lib/agenix
  sudo age-keygen -pq -o /var/lib/agenix/key.txt
  ```

- Print its public key, then add it to `agenix-rules.nix` and re-encrypt the secrets: `sudo age-keygen -y /var/lib/agenix/key.txt`

## Editing secrets

Run from this directory, inside `nix develop`, with `<identity>` being either:

- `~/.config/age/admin.key`
- `~/.config/age/yubikey.txt`, the YubiKey identity, installed on hosts with the YubiKey profile from `keys/yubikey.nix`

Commands:

- Edit or create a secret: `agenix -e <name>.age -i <identity>`
- Print a secret: `agenix -d <name>.age -i <identity>`
- Re-encrypt after changing keys: `agenix -r -i <identity>`
