{ config, lib, ... }:
with lib;
let
  pal-576i50 = "PAL-576i50";
  pal-288p50 = "PAL-288p50";
in
{
  options.nixretro.video = {
    enable = mkOption {
      type = types.bool;
      default = false;
    };
    mode = mkOption {
      type = types.enum [
        pal-576i50
        pal-288p50
      ];
      default = pal288p50;
    };
    margin.left = mkOption {
      type = types.ints.unsigned;
      default = 0;
    };
    margin.right = mkOption {
      type = types.ints.unsigned;
      default = 0;
    };
  };

  config =
    with config.nixretro;
    lib.mkIf video.enable {
      hardware.raspberry-pi.configtxt.settings.all = {
        enable_tvout = true;
      };

      hardware.raspberry-pi.configtxt.deviceTreeOverlays.all = [
        {
          vc4-kms-v3d = {
            composite = true;
            cma-128 = true;
          };
        }
      ];

      boot.kernelParams =
        let
          videoMode =
            if video.mode == pal-576i50 then
              "720x576@50ie"
            else if video.mode == pal-288p50 then
              "720x288@50e"
            else
              abort "Unsupported mode";
          videoNorm =
            if video.mode == pal-576i50 then
              "PAL"
            else if video.mode == pal-288p50 then
              "PAL"
            else
              abort "Unsupported mode";
          leftMargin = if video.margin.left > 0 then ",margin_left=${toString video.margin.left}" else "";
          rightMargin = if video.margin.right > 0 then ",margin_right=${toString video.margin.right}" else "";
        in
        [
          "video=Composite-1:${videoMode}${leftMargin}${rightMargin}"
          "vc4.tv_norm=${videoNorm}"
        ];
    };
}
