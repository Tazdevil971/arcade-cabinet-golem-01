{ config, lib, ... }: with lib;
{
  options.nixretro.video = {
    enable = mkOption {
      type = types.bool;
      default = false;
    };
    mode = mkOption {
      type = types.enum [ "PAL@720x576@50ie" ];
      default = "PAL@720x576@50ie";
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
          };
        }
      ];

      boot.kernelParams =
        let
          videoMode =
            if video.mode == "PAL@720x576@50ie" then "Composite-1:720x576@50ie" else abort "Unsupported mode";
          videoNorm = if video.mode == "PAL@720x576@50ie" then "PAL" else abort "Unsupported mode";
          leftMargin = if video.margin.left > 0 then ",margin_left=${toString video.margin.left}" else "";
          rightMargin = if video.margin.right > 0 then ",margin_right=${toString video.margin.right}" else "";
        in
        [
          "video=${videoMode}${leftMargin}${rightMargin}"
          "vc4.tv_norm=${videoNorm}"
        ];
    };
}
