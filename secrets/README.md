# Secrets

Encrypted with [agenix](https://github.com/ryantm/agenix) to post-quantum age keys.
`agenix-rules.nix` lists the public keys allowed to decrypt each file.

Run from this directory, inside `nix develop`:

- Edit or create a secret: `agenix -e <name>.age -i ~/.config/age/admin.key`
- Print a secret: `agenix -d <name>.age -i ~/.config/age/admin.key`
- Re-encrypt after changing keys: `agenix -r -i ~/.config/age/admin.key`
- Get a host public key: `sudo age-keygen -y /var/lib/agenix/key.txt`
