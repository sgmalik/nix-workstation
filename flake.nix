{
  description = "Surya's reproducible macOS workstation";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs@{ self, nix-darwin, home-manager, ... }:
    let
      host = import ./host.nix;
      inherit (host) system username;
    in {
      darwinConfigurations.work-mac = nix-darwin.lib.darwinSystem {
        inherit system;
        specialArgs = { inherit inputs self username; };
        modules = [
          ./darwin
          home-manager.darwinModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "hm-backup";
              extraSpecialArgs = { inherit inputs self username; };
              users.${username} = import ./home;
            };
          }
        ];
      };

      packages.${system}.darwin-rebuild =
        nix-darwin.packages.${system}.darwin-rebuild;

      formatter.${system} = inputs.nixpkgs.legacyPackages.${system}.nixfmt-rfc-style;
    };
}
