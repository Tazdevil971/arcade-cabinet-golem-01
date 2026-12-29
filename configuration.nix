{ ... }:
{
  imports = [ ./hardware-configuration.nix ];

  qt.enable = true;

  nixretro.video = {
    enable = true;
    output = "rpi-composite";
    composite = {
      mode = "PAL-288p50";
      margin.left = 60;
      margin.right = 33;
    };
  };

  nixretro.audio = {
    enable = true;
    output = "rpi-I2S-PCM5102A-balatro";
  };

  nixretro.library = {
    path = "/srv/Library";

    samba.enable = true;
    scraper.enable = true;
  };
}
