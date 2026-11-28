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

        overlays = [ ];
      };

      root = ./.;

      hosts = import ./hosts;

      mkNode = hostname: host: {
        imports = [ ./hosts/${hostname} ];

        deployment = {
          targetHost = hostname;
          allowLocalDeployment = true;
        };

        profile = {
          inherit hostname;
          inherit (host) username ip;
          lanInterface = host.lanInterface or null;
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

      checks = import ./nix/checks.nix {
        inherit pkgs root;
      };

      checkArgs = map (name: pkgs.lib.escapeShellArg ".#checks.${system}.${name}") (
        builtins.attrNames checks
      );

      flake-checks = pkgs.writeShellApplication {
        name = "flake-checks";
        runtimeInputs = [ pkgs.git ];
        text = ''
          root="$(git rev-parse --show-toplevel)"
          nix build ${toString checkArgs} --out-link "$root/.direnv/check-results/result" "$@"
        '';
      };
    in
    {
      inherit colmenaHive;

      checks.${system} = checks;

      nixosConfigurations = colmenaHive.nodes;

      devShells.${system}.default = pkgs.mkShell {
        buildInputs = [
          colmena.packages.${system}.colmena
          agenix.packages.${system}.default
          flake-checks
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
