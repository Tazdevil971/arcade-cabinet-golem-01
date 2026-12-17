{
  inputs = {
    # Wait to upgrade, RPI kernel is broken with 26.11 tooling
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    utils.url = "github:numtide/flake-utils";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      utils,
      nixos-hardware,
      home-manager,
      ...
    }@inputs:
    let
      golem-overlay = final: prev: {
        pegasus-golem = final.callPackage ./pkgs/pegasus.nix { };
      };
    in
    {
      nixosConfigurations.golem-01 =
        let
          system = "aarch64-linux";
        in
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs system; };
          modules = [
            {
              nixpkgs.overlays = [ golem-overlay ];
            }
            nixos-hardware.nixosModules.raspberry-pi-4
            ./configuration.nix
            ./modules/networking.nix
            ./modules/raspberry.nix
            ./modules/ssh.nix
            ./modules/video.nix
            ./modules/audio.nix
            ./modules/share.nix
            ./modules/pegasus.nix
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.users.davide = ./home/davide.nix;
            }
          ];
        };

      overlays.default = golem-overlay;
    }
    // utils.lib.eachDefaultSystem (
      system:
      let
        golem-pkgs = import nixpkgs {
          inherit system;
          overlays = [ golem-overlay ];
        };
      in
      {
        packages = {
          inherit (golem-pkgs) pegasus-golem;
        };
      }
    );
}
