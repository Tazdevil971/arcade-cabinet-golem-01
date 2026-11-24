{ pkgs, lib, ... }:
{
  hardware.enableRedistributableFirmware = true;
  hardware.graphics.enable = true;

  boot.loader.generic-extlinux-compatible = {
    enable = true;

    # Omit FDTDIR so U-Boot can pass through the firmware-provided,
    # config.txt-overlaid device tree.
    useGenerationDeviceTree = false;
  };

  # These become kernel arguments in extlinux.conf's APPEND line.
  boot.kernelParams = [
    "console=ttyAMA0,115200n8"
    "console=tty0"
  ];
  boot.consoleLogLevel = 7;

  # Have NixOS render config.txt and manage the firmware partition.
  hardware.raspberry-pi.firmware = {
    enable = true;
    uboot.enable = true;
  };

  hardware.raspberry-pi.configtxt.settings.all = {
    camera_auto_detect = false;
    display_auto_detect = false;
    enable_uart = true;
  };

  hardware.raspberry-pi.configtxt.deviceTreeOverlays.all = [
    { disable-bt = { }; }
  ];

  nixretro.video = {
    enable = true;
    mode = "PAL-576i50";
    margin = {
      left = 12;
      right = 12;
    };
  };

  nixretro.audio = {
    enable = true;
    mode = "I2S-PCM5102A";
  };
}
