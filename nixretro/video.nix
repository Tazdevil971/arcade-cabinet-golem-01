{ lib, ... }:
with lib;
let
  consts = import common/constants.nix;
in
{
  imports = [
    ./video/rpi-composite.nix
  ];

  options.nixretro.video = {
    internal = {
      width = mkOption {
        type = types.ints.unsigned;
        internal = true;
      };

      height = mkOption {
        type = types.ints.unsigned;
        internal = true;
      };

      rate = mkOption {
        type = types.ints.unsigned;
        internal = true;
      };
    };

    enable = mkOption {
      type = types.bool;
      default = false;
    };

    output = mkOption {
      type = types.enum [
        consts.rpi-composite
      ];
      default = consts.rpi-composite;
    };
  };
}
