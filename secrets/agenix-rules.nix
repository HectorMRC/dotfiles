let
  dell-xps = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIL2KqJBUd34rnyLwW0+jdz1fvYSoM/Zemhk0yGyQsbaG";
  zimablade = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGzazjDoj2BB2VGj3V5X9SKDHFkMF/J7tdsv8UpDak9+";
in
{
  "dell-xps-netbird-setup-key.age".publicKeys = [
    dell-xps
  ];
  "zimablade-ntfy-url.age".publicKeys = [
    dell-xps
    zimablade
  ];
  "zimablade-netbird-setup-key.age".publicKeys = [
    dell-xps
    zimablade
  ];
  "zimablade-cloudflare-tunnel-token.age".publicKeys = [
    dell-xps
    zimablade
  ];
}
