{
  description = "Hector's infrastructure";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    colmena = {
      url = "github:zhaofengli/colmena";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    comin = {
      url = "github:nlewo/comin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      colmena,
      home-manager,
      comin,
      agenix,
      ...
    }:
    let
      system = "x86_64-linux";

      pkgs = import nixpkgs {
        inherit system;

        overlays = [ comin.overlays.default ];
      };

      root = ./.;

      hosts =
        let
          declared = import ./hosts;
          dirs = builtins.attrNames (
            pkgs.lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./hosts)
          );
        in
        assert pkgs.lib.assertMsg (
          builtins.attrNames declared == dirs
        ) "hosts/default.nix must declare exactly the directories in hosts/";
        declared;

      mkNode = hostname: host: {
        imports = [ ./hosts/${hostname} ];

        deployment = {
          targetHost = hostname;
          allowLocalDeployment = true;
        };

        profile = {
          inherit hostname;
          inherit (host) username ip;
        };
      };

      colmenaHive = colmena.lib.makeHive (
        {
          meta = {
            nixpkgs = pkgs;
            specialArgs = { inherit root hosts; };
          };

          defaults = {
            imports = [
              home-manager.nixosModules.home-manager
              comin.nixosModules.comin
              agenix.nixosModules.default
            ];

            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              sharedModules = [ ];
              extraSpecialArgs = { inherit root; };
            };
          };
        }
        // builtins.mapAttrs mkNode hosts
      );

      templates = import (root + /templates);

      lintChecks = import (root + /nix/checks.nix) {
        inherit pkgs root;
      };

      checks =
        assert pkgs.lib.assertMsg (
          builtins.intersectAttrs lintChecks colmenaHive.toplevel == { }
        ) "host names must not collide with check names";
        lintChecks // colmenaHive.toplevel;
    in
    {
      inherit colmenaHive templates;

      checks.${system} = checks;

      nixosConfigurations = colmenaHive.nodes;

      devShells.${system}.default = pkgs.mkShell {
        buildInputs = [
          colmena.packages.${system}.colmena
          agenix.packages.${system}.default
        ];
        packages = with pkgs; [
          actionlint
          biome
          lua-language-server
          nixd
          nixfmt
          nodejs
          stylua
          tombi
          typescript-language-server
          yamllint
        ];
      };
    };
}
