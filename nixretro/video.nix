{ lib, ... }:
with lib;
let
  pal-576i50 = "PAL-576i50";
  pal-288p50 = "PAL-288p50";
  composite = "composite";
in
{
  imports = [
    ./video/composite.nix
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
        composite
      ];
      default = composite;
    };

    composite = {
      mode = mkOption {
        type = types.enum [
          pal-576i50
          pal-288p50
        ];
        default = pal288p50;
      };

      margin = {
        left = mkOption {
          type = types.ints.unsigned;
          default = 0;
        };
        right = mkOption {
          type = types.ints.unsigned;
          default = 0;
        };
        top = mkOption {
          type = types.ints.unsigned;
          default = 0;
        };
        bottom = mkOption {
          type = types.ints.unsigned;
          default = 0;
        };
      };
    };
  };
}
