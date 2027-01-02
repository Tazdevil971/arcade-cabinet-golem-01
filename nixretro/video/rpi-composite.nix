{ config, lib, ... }:
let
  cfg = config.nixretro;
  consts = import ../common/constants.nix;
in
{
  options.nixretro.video.composite = {
    mode = lib.mkOption {
      type = lib.types.enum [
        consts.pal-576i50
        consts.pal-288p50
      ];
      default = consts.pal-288p50;
    };

    margin = {
      left = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 0;
      };
      right = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 0;
      };
      top = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 0;
      };
      bottom = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 0;
      };
    };
  };

  config = lib.mkIf (cfg.video.enable && cfg.video.output == consts.rpi-composite) {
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
      with cfg.video.composite;
      let
        videoMode =
          if mode == consts.pal-576i50 then
            "720x576@50ie"
          else if mode == consts.pal-288p50 then
            "720x288@50e"
          else
            abort "Unsupported mode";
        videoNorm =
          if mode == consts.pal-576i50 || mode == consts.pal-288p50 then "PAL" else abort "Unsupported mode";
        leftMargin = if margin.left > 0 then ",margin_left=${toString margin.left}" else "";
        rightMargin = if margin.right > 0 then ",margin_right=${toString margin.right}" else "";
        topMargin = if margin.top > 0 then ",margin_top=${toString margin.top}" else "";
        bottomMargin = if margin.bottom > 0 then ",margin_bottom=${toString margin.bottom}" else "";
      in
      [
        "video=Composite-1:${videoMode}${leftMargin}${rightMargin}${topMargin}${bottomMargin}"
        "vc4.tv_norm=${videoNorm}"
      ];

    nixretro.video.internal =
      with cfg.video.composite;
      if mode == consts.pal-576i50 then
        {
          width = 720;
          height = 576;
          rate = 50;
        }
      else if mode == consts.pal-288p50 then
        {
          width = 720;
          height = 288;
          rate = 50;
        }
      else
        abort "Unsupported mode";
  };
}
