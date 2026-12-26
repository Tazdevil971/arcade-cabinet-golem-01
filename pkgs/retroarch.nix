{
  pkgs,
  lib,
  ...
}:
let
  mkRetroArchLauncher =
    name: core: settings:
    let
      # Wrapper settings are appended to RetroArch's configuration.
      retroarchWrapper = pkgs.retroarch-bare.wrapper {
        cores = [ ];
        inherit settings;
      };

      corePath = "${core}${core.libretroCore}/${core.core}_libretro.so";
    in
    pkgs.writeShellScriptBin "retroarch-${name}" ''
      exec "${lib.getExe retroarchWrapper}" \
        -v \
        --libretro="${corePath}" \
        "$@"
    '';

  commonConfig =
    {
      width,
      height,
      rate,
    }:
    {
      # Input
      input_driver = "null";
      input_joypad_driver = "udev";
      desktop_menu_enable = "false";

      # Avoid unnecessary audio processing
      audio_enable = "true";

      audio_driver = "pipewire";
      audio_out_rate = "48000";
      audio_sync = "true";
      audio_rate_control = "true";
      audio_latency = "64";

      video_driver = "gl";
      video_context_driver = "kms-egl";
      video_fullscreen = "true";
      video_fullscreen_x = (toString width);
      video_fullscreen_y = (toString height);
      video_refresh_rate = (toString rate);

      # Use the entire raster
      aspect_ratio_index = "20";
      video_aspect_ratio_auto = "false";
      video_aspect_ratio = "2.5";
      video_force_aspect = "true";

      # Allow fractional scaling to fill the output
      video_scale_integer = "false";
      video_smooth = "false";

      video_crop_overscan = "false";

      # Disable annoying error
      gamemode_enable = "false";
    };

  libretro = pkgs.libretro;
in
{
  snes-launcher = args: mkRetroArchLauncher "snes" libretro.bsnes (commonConfig args);
}
