{
  description = "NixOS-Konfiguration für Lucas Laptop und Gaming-PC";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      url = "github:nix-community/stylix/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Claude Code: stündlich aktualisiert, direkt aus Anthropics nativen Releases
    claude-code = {
      url = "github:sadjow/claude-code-nix";
    };

    claude-desktop = {
      url = "github:aaddrick/claude-desktop-debian";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-minecraft = {
      url = "github:Infinidoge/nix-minecraft";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, firefox-addons, agenix, stylix, ... }@inputs:
  let
    system = "x86_64-linux";
  in {
    nixosConfigurations = {
      laptop = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs; };
        modules = [
          ./hosts/laptop/default.nix
          ./modules/nixos/default.nix
          agenix.nixosModules.default  
          home-manager.nixosModules.home-manager
          ./modules/home-manager.nix
          stylix.nixosModules.stylix
        ];
      };

      pc = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs; };
        modules = [
          ./hosts/pc/default.nix
          ./modules/nixos/default.nix
          agenix.nixosModules.default  
          home-manager.nixosModules.home-manager
          ./modules/home-manager.nix
          stylix.nixosModules.stylix
        ];
      };

      # Oracle-Cloud-VM (ARM, headless)
      oracle = nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        specialArgs = { inherit inputs; };
        modules = [
          ./hosts/oracle/default.nix
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "hm-bak";
              users.luca = import ./modules/home/server.nix;
              extraSpecialArgs = { inherit inputs; };
            };
          }
        ];
      };
    };

    homeConfigurations.luca = home-manager.lib.homeManagerConfiguration {
      pkgs = nixpkgs.legacyPackages.${system};
      extraSpecialArgs = { inherit inputs; };
      modules = [ ./modules/home/default.nix ];
    };
  };
}