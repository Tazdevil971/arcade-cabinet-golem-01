{
  pkgs,
  lib,
  config,
}:
let
  mkRetroArchLauncher =
    name: core: extraConfig:
    let
      appendConfig = extraConfig // {
        assets_directory = "${pkgs.retroarch-assets}/share/retroarch/assets";
        joypad_autoconfig_dir = "${pkgs.golem.retroarch-joypad-autoconfig}/share/libretro/autoconfig";
        # libretro_info_path is not required as we load the core directly
      };
      appendConfigFile = pkgs.writeText "declarative-retroarch.cfg" (
        lib.generators.toKeyValue {
          mkKeyValue = lib.generators.mkKeyValueDefault {
            mkValueString = v: ''"${v}"'';
          } " = ";
        } appendConfig
      );

      corePath = "${core}${core.libretroCore}/${core.core}_libretro.so";
    in
    pkgs.writeShellScriptBin "retroarch-${name}" ''
      export XDG_CONFIG_HOME="''${GAME_CONFIG_HOME:-''${XDG_CONFIG_HOME:-}}"
      export XDG_CACHE_DIR="''${GAME_CACHE_DIR:-''${XDG_CACHE_DIR:-}}"
      export XDG_RUNTIME_DIR="''${GAME_RUNTIME_DIR:-''${XDG_RUNTIME_DIR:-}}"

      exec "${lib.getExe pkgs.retroarch-bare}" \
        -v \
        --libretro="${corePath}" \
        --appendconfig="${appendConfigFile}" \
        "''${RETROARCH_CONFIG_FILE:+--config="$RETROARCH_CONFIG_FILE"}" \
        "$@"
    '';

  commonConfig = {
    input_driver = "null";
    desktop_menu_enable = "false";

    #
    # Audio config
    #
    audio_enable = "true";

    audio_driver = "pipewire";
    audio_out_rate = "48000";
    audio_sync = "true";
    audio_rate_control = "true";
    audio_latency = "64";

    #
    # Video config
    #
    video_driver = "gl";
    video_context_driver = "kms-egl";
    video_fullscreen = "true";
    video_fullscreen_x = (toString config.nixretro.video.internal.width);
    video_fullscreen_y = (toString config.nixretro.video.internal.height);
    video_refresh_rate = (toString config.nixretro.video.internal.rate);

    # Use the entire raster
    aspect_ratio_index = "20";
    video_aspect_ratio_auto = "false";
    video_aspect_ratio = "2.5";
    video_force_aspect = "true";

    # Allow fractional scaling to fill the output
    video_scale_integer = "false";
    video_smooth = "false";
    video_crop_overscan = "false";

    #
    # Joypad config
    #
    # Use SDL2 for the joypad, so that we can reuse the joypad config across modules
    input_joypad_driver = "sdl2";
    # Quit is start + select
    input_quit_gamepad_combo = "4";
  };

  libretro = pkgs.libretro;
in
{
  snes-launcher = mkRetroArchLauncher "snes" libretro.bsnes commonConfig;
}
