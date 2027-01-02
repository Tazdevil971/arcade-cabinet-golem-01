{
  nixpkgs.overlays = [
    (final: prev: {
      nixretro = import ./pkgs { pkgs = final; };
    })
  ];
}
