{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    utils.url = "github:numtide/flake-utils";
    home-manager.url = "github:nix-community/home-manager/release-26.11";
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
        retroarch-golem = final.callPackage ./pkgs/retroarch.nix { };

        # Raspberry Pi kernel with the upstream __u128 tools-header backport
        # applied; see pkgs/linux-rpi.nix and patches/rpi-u128.patch.
        linux-rpi-golem = final.callPackage ./pkgs/linux-rpi.nix {
          nixosHardware = nixos-hardware.outPath;
        };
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
            # TEMPORARY: rebuild the very kernel nixos-hardware pins (same
            # version, defconfig and source) with the upstream __u128
            # tools-header backport, so tools/bpf/resolve_btfids builds against
            # Nixpkgs' newer arm64 UAPI headers. Delete this once the pinned
            # kernel includes 10a47fb67340.
            ({ lib, pkgs, ... }: {
              boot.kernelPackages = lib.mkForce (pkgs.linuxPackagesFor pkgs.linux-rpi-golem);
            })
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
