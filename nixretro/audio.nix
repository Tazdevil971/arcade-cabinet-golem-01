{
  lib,
  ...
}:
with lib;
let
  consts = import common/constants.nix;
in
{
  imports = [
    ./audio/rpi-i2s-pcm5102a.nix
    ./audio/pipewire.nix
  ];

  options.nixretro.audio = {
    internal = {
      output-sink-name = mkOption {
        type = types.str;
        internal = true;
      };
    };

    enable = mkOption {
      type = types.bool;
      default = false;
    };

    output = mkOption {
      type = types.enum [
        consts.rpi-i2s-pcm5102a-generic
        consts.rpi-i2s-pcm5102a-balatro
      ];
      default = consts.rpi-i2s-pcm5102a-generic;
    };
  };
}
