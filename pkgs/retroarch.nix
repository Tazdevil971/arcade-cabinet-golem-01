{ pkgs, lib }:
let
  mkRetroArchLauncher = name: core: settings: 
    let
      # This is the only proper way to override the appended setting
      retroarchWrapper = pkgs.retroarch-bare.wrapper { cores = []; inherit settings; };
      corePath = "${core}${core.libretroCore}/${core.core}_libretro.so";
    in pkgs.writeShellScriptBin "retroarch-${name}" ''
    #!/usr/bin/env bash
    exec "${lib.getExe retroarchWrapper}" -v --libretro="${corePath}" "$1"
  '';
  commonConfig = {
    input_driver = "null";
    input_joypad_driver = "udev";
    desktop_menu_enable = "false";
  };
  libretro = pkgs.libretro;
in
{
  snes = mkRetroArchLauncher "snes" libretro.bsnes commonConfig;
}
