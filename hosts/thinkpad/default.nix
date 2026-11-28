{ root, ... }:
let
  home = root + /home-manager;
in
{
  imports = [
    ./hardware.nix
    (root + /profiles/base.nix)
    (root + /profiles/laptop.nix)
  ];

  system.stateVersion = "25.11";

  home-manager.sharedModules = [
    (home + "/programs/gh.nix")
    (home + "/programs/pi/linear.nix")
    (home + "/programs/pi/sentry.nix")
    (
      { pkgs, ... }:
      {
        home.stateVersion = "25.11";

        home.packages = with pkgs; [
          postman
          slack
        ];

        version-control-system.user = {
          name = "HectorMRC";
          email = "hector.morales@veecle.io";
        };
      }
    )
  ];
}
