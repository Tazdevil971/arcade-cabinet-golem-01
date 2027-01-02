{ lib, ... }:
let
  consts = import ../common/constants.nix;
in
{
  imports = [
    ./rpi-composite.nix
  ];

  options.nixretro.video = {
    internal = {
      width = lib.mkOption {
        type = lib.types.ints.unsigned;
        internal = true;
      };

      height = lib.mkOption {
        type = lib.types.ints.unsigned;
        internal = true;
      };

      rate = lib.mkOption {
        type = lib.types.ints.unsigned;
        internal = true;
      };
    };

    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
    };

    output = lib.mkOption {
      type = lib.types.enum [
        consts.rpi-composite
      ];
      default = consts.rpi-composite;
    };
  };
}
