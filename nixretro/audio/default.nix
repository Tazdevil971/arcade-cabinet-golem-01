{
  lib,
  ...
}:
let
  consts = import ../common/constants.nix;
in
{
  imports = [
    ./rpi-i2s-pcm5102a.nix
    ./pipewire.nix
  ];

  options.nixretro.audio = {
    internal = {
      output-sink-name = lib.mkOption {
        type = lib.types.str;
        internal = true;
      };
    };

    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
    };

    output = lib.mkOption {
      type = lib.types.enum [
        consts.rpi-i2s-pcm5102a-generic
        consts.rpi-i2s-pcm5102a-balatro
      ];
      default = consts.rpi-i2s-pcm5102a-generic;
    };
  };
}
