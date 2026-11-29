let
  admin = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKdUvdD+NWcwnmDPM5ReY9so1jR/Oho7idYx7wbCq2Lv";

  dell-xps = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIL2KqJBUd34rnyLwW0+jdz1fvYSoM/Zemhk0yGyQsbaG";
  zimablade = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGzazjDoj2BB2VGj3V5X9SKDHFkMF/J7tdsv8UpDak9+";
in
{
  "dell-xps-netbird-setup-key.age".publicKeys = [
    admin
    dell-xps
  ];
  "zimablade-cloudflare-token.age".publicKeys = [
    admin
    zimablade
  ];
  "zimablade-cloudflare-tunnel-token.age".publicKeys = [
    admin
    zimablade
  ];
  "zimablade-netbird-setup-key.age".publicKeys = [
    admin
    zimablade
  ];
  "zimablade-ntfy-url.age".publicKeys = [
    admin
    zimablade
  ];
}
