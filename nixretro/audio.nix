{
  lib,
  ...
}:
with lib;
let
  i2s-pcm5102a = "I2S-PCM5102A";
  i2s-pcm5102a-balatro = "balatro";
in
{
  imports = [
    ./audio/balatro.nix
    ./audio/i2s-pcm5102a.nix
    ./audio/pipewire.nix
  ];

  options.nixretro.audio = {
    enable = mkOption {
      type = types.bool;
      default = false;
    };

    output = mkOption {
      type = types.enum [
        i2s-pcm5102a
        i2s-pcm5102a-balatro
      ];
      default = i2s-pcm5102a;
    };
  };
}
