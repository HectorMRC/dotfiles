# Keys

## YubiKey

### FIDO2 SSH Keys

Create and manage hardware-backed Ed25519 SSH credentials using a YubiKey.

#### Requirements

- FIDO2-compatible YubiKey with resident credential support.
- Configured FIDO2 PIN.
- OpenSSH 8.4 or newer (for `verify-required`).
- YubiKey firmware 5.2.3 or newer (for `ed25519-sk`).

#### Generate a resident SSH key

```bash
ssh-keygen -t ed25519-sk -O resident -O verify-required
```

Output files:

- `id_ed25519_sk`: Private-key handle containing a reference to the credential stored on the YubiKey.
It does NOT contain the actual private key, but should still be protected.
It is needed alongside the physical YubiKey to use the credential.
- `id_ed25519_sk.pub`: Public SSH key, used to configure authentication on remote servers and services.
Can be freely distributed.

#### Recover resident SSH keys

Retrieves resident SSH credentials from the YubiKey and recreates the corresponding local key-handle and `.pub` files in the current working directory.

```bash
ssh-keygen -K
```

#### List resident credentials

```bash
ykman fido credentials list
```

#### Delete a resident credential

```bash
ykman fido credentials delete <credential-id>
```

### Age Identity

Create and manage hardware-backed [age](https://age-encryption.org/) identities using a YubiKey and `age-plugin-yubikey`.

#### Requirements

- YubiKey 4 or 5 with PIV support.
- Configured YubiKey PIN.
- `age` and `age-plugin-yubikey`.
- PC/SC service enabled on NixOS.

```nix
{
  services.pcscd.enable = true;

  environment.systemPackages = with pkgs; [
    age
    age-plugin-yubikey
  ];
}
```

#### Generate an age identity

```bash
age-plugin-yubikey
```

#### Export identity file

Exports the identity descriptor needed by age to locate the corresponding YubiKey credential.
Replace `SLOT` with the selected PIV slot.

```bash
age-plugin-yubikey --identity --slot SLOT
```

File security:
- `yubikey-identity.txt` is not the actual private key; the cryptographic key material is stored on the YubiKey.
It can be regenerated when needed.
- The age recipient (`age1...`) is public and can be shared or committed to Git.

#### List recipients

```bash
age-plugin-yubikey --list
```
