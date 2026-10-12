{ pkgs, lib, ... }:
{
  hardware.enableRedistributableFirmware = true;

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
    "video=Composite-1:720x576@50ie" # PAL; use 720x480@60ie for NTSC
    "vc4.tv_norm=PAL"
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
    enable_tvout = true;
  };
  hardware.raspberry-pi.configtxt.deviceTreeOverlays.all = [
    { disable-bt = {}; }
    { vc4-kms-v3d = { composite = true; }; }
  ];
}
