{
  lib,
  config,
  pkgs,
  ...
}:
let
  retroarch = import ./retroarch.nix { inherit pkgs lib config; };
  noop = pkgs.writeShellScriptBin "oopsie-launcher" ''

    echo "Whoopsie, unimplemented launcher";
    exit 1
  '';
in
{
  options.nixretro.software.internal = {
    atari2600-launcher = lib.mkOption {
      type = lib.types.package;
      default = noop;
      internal = true;
    };

    intellivision-launcher = lib.mkOption {
      type = lib.types.package;
      default = noop;
      internal = true;
    };

    nes-launcher = lib.mkOption {
      type = lib.types.package;
      default = noop;
      internal = true;
    };

    snes-launcher = lib.mkOption {
      type = lib.types.package;
      default = retroarch.snes-launcher;
      internal = true;
    };

    gb-launcher = lib.mkOption {
      type = lib.types.package;
      default = noop;
      internal = true;
    };

    gbc-launcher = lib.mkOption {
      type = lib.types.package;
      default = noop;
      internal = true;
    };

    gba-launcher = lib.mkOption {
      type = lib.types.package;
      default = noop;
      internal = true;
    };

    mastersystem-launcher = lib.mkOption {
      type = lib.types.package;
      default = noop;
      internal = true;
    };

    megadrive-launcher = lib.mkOption {
      type = lib.types.package;
      default = noop;
      internal = true;
    };

    segacd-launcher = lib.mkOption {
      type = lib.types.package;
      default = noop;
      internal = true;
    };

    sega32x-launcher = lib.mkOption {
      type = lib.types.package;
      default = noop;
      internal = true;
    };

    saturn-launcher = lib.mkOption {
      type = lib.types.package;
      default = noop;
      internal = true;
    };

    psx-launcher = lib.mkOption {
      type = lib.types.package;
      default = noop;
      internal = true;
    };
  };
}
