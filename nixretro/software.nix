{
  lib,
  config,
  pkgs,
  ...
}:
with lib;
let
  retroarch = import software/retroarch.nix { inherit pkgs lib config; };
  noop = pkgs.writeShellScriptBin "oopsie-launcher" ''

    echo "Whoopsie, unimplemented launcher";
    exit 1
  '';
in
{
  options.nixretro.software.internal = {
    atari2600-launcher = mkOption {
      type = types.package;
      default = noop;
      internal = true;
    };

    intellivision-launcher = mkOption {
      type = types.package;
      default = noop;
      internal = true;
    };

    nes-launcher = mkOption {
      type = types.package;
      default = noop;
      internal = true;
    };

    snes-launcher = mkOption {
      type = types.package;
      default = retroarch.snes-launcher;
      internal = true;
    };

    gb-launcher = mkOption {
      type = types.package;
      default = noop;
      internal = true;
    };

    gbc-launcher = mkOption {
      type = types.package;
      default = noop;
      internal = true;
    };

    gba-launcher = mkOption {
      type = types.package;
      default = noop;
      internal = true;
    };

    mastersystem-launcher = mkOption {
      type = types.package;
      default = noop;
      internal = true;
    };

    megadrive-launcher = mkOption {
      type = types.package;
      default = noop;
      internal = true;
    };

    segacd-launcher = mkOption {
      type = types.package;
      default = noop;
      internal = true;
    };

    sega32x-launcher = mkOption {
      type = types.package;
      default = noop;
      internal = true;
    };

    saturn-launcher = mkOption {
      type = types.package;
      default = noop;
      internal = true;
    };

    psx-launcher = mkOption {
      type = types.package;
      default = noop;
      internal = true;
    };
  };
}
