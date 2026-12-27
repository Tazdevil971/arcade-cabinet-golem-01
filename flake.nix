{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    utils.url = "github:numtide/flake-utils";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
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
      golemPkgs = pkgs: {
        pegasus-golem = pkgs.callPackage ./pkgs/pegasus.nix { };
        retroarch-golem = pkgs.callPackage ./pkgs/retroarch.nix { };
      };
      golemSystem = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [
          (
            let
              pkgsCross = import nixpkgs {
                localSystem = "x86_64-linux";
                crossSystem = "aarch64-linux";
              };
              rpi4-kernel = pkgsCross.callPackage "${nixos-hardware}/raspberry-pi/common/kernel.nix" {
                rpiVersion = 4;
              };
            in
            {
              boot.kernelPackages = pkgsCross.linuxPackagesFor rpi4-kernel;
            }
          )
          {
            time.timeZone = "Europe/Rome";
            networking.hostName = "golem-01";
            nixpkgs.overlays = [ (final: prev: (golemPkgs final)) ];
            nixpkgs.system = "aarch64-linux";
          }
          nixos-hardware.nixosModules.raspberry-pi-4
          ./nixretro/nixretro.nix
          ./configuration.nix
          ./modules/networking.nix
          ./modules/raspberry.nix
          ./modules/ssh.nix
          ./modules/pegasus.nix
          ./modules/nix.nix
          ./modules/users.nix
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.users.davide = ./home/davide.nix;
          }
          {
            # This option defines the first version of NixOS you have installed on this particular machine,
            # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
            #
            # Most users should NEVER change this value after the initial install, for any reason,
            # even if you've upgraded your system to a new NixOS release.
            #
            # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
            # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
            # to actually do that.
            #
            # This value being lower than the current NixOS release does NOT mean your system is
            # out of date, out of support, or vulnerable.
            #
            # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
            # and migrated your data accordingly.
            #
            # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
            system.stateVersion = "25.11"; # Did you read the comment?
          }
        ];
      };
    in
    {
      nixosConfigurations.golem-01 = golemSystem;
      nixosModules.default = ./nixretro/nixretro.nix;
    }
    // utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
        };
      in
      {
        devShells.default = import ./utils/shell.nix { inherit pkgs; };

        packages = {
          golem-toplevel = golemSystem.config.system.build.toplevel;
        }
        // (golemPkgs pkgs);
      }
    );
}
