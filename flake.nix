{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    home-manager.url = "github:nix-community/home-manager/release-26.05";
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      nixos-hardware,
      home-manager,
      ...
    }@inputs:
    {
      nixosConfigurations.golem-01 =
        let
          system = "aarch64-linux";
        in
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs system; };
          modules = [
            nixos-hardware.nixosModules.raspberry-pi-4
            ./configuration.nix
            ./modules/networking.nix
            ./modules/raspberry.nix
            ./modules/ssh.nix
            ./modules/video.nix
            ./modules/audio.nix
            ./modules/share.nix
            ./modules/build-machines.nix
            ./modules/pegasus.nix
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.users.davide = ./home/davide.nix;
              home-manager.users.root = ./home/root.nix;
            }
          ];
        };
    };
}
