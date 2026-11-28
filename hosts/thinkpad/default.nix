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
    (home + "/ai/pi/linear.nix")
    (home + "/ai/pi/sentry.nix")
    (home + "/vcs/gh.nix")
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
