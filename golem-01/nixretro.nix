{ ... }:
{
  nixretro.audio = {
    enable = true;
    output = "rpi-I2S-PCM5102A-balatro";
  };

  nixretro.video = {
    enable = true;
    output = "rpi-composite";
    composite = {
      mode = "PAL-288p50";
      margin.left = 60;
      margin.right = 33;
    };
  };

  nixretro.library = {
    path = "/srv/Library";
    password = "emet";

    dufs.enable = true;
    samba = {
      enable = true;
      name = "Library";
      setup-samba = true;
    };
    usb.enable = true;

    skyscraper.enable = true;
  };

  nixretro.frontend = {
    enable = true;
    variant = "pegasus";
  };
}
