{ ... }:
{
  imports = [ ./hardware-configuration.nix ];

  qt.enable = true;

  nixretro.video = {
    enable = true;
    output = "composite";
    composite = {
      mode = "PAL-288p50";
      margin.left = 60;
      margin.right = 33;
    };
  };

  nixretro.audio = {
    enable = true;
    output = "balatro";
  };
}
