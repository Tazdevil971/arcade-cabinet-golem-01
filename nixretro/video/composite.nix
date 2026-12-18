{ config, lib, ... }:
with lib;
with config.nixretro;
let
  pal-576i50 = "PAL-576i50";
  pal-288p50 = "PAL-288p50";
  composite = "composite";
in
lib.mkIf (video.enable && video.output == composite) {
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
    with video.composite;
    let
      videoMode =
        if mode == pal-576i50 then
          "720x576@50ie"
        else if mode == pal-288p50 then
          "720x288@50e"
        else
          abort "Unsupported mode";
      videoNorm = if mode == pal-576i50 || mode == pal-288p50 then "PAL" else abort "Unsupported mode";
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
    with video.composite;
    if mode == pal-576i50 then
      {
        width = 720;
        height = 576;
        rate = 50;
      }
    else if mode == pal-288p50 then
      {
        width = 720;
        height = 288;
        rate = 50;
      }
    else
      abort "Unsupported mode";
}
