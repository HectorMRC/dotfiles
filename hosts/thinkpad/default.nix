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

  home-manager.sharedModules = [
    (home + "/gh.nix")
    (home + "/pi/linear.nix")
    (home + "/pi/sentry.nix")
    (
      { pkgs, ... }:
      {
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
