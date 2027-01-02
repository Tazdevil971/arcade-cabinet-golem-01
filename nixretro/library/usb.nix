{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.nixretro;
in
{
  options.nixretro.library.usb = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
    };
  };
}