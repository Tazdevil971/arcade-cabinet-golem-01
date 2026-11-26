{ pkgs, lib }:
let
  mkRetroArchLauncher = name: core: config: 
    let
      configFile = pkgs.writeText "retroarch-${name}.cfg" (
        lib.concatStringsSep "\n" (lib.mapAttrsToList (n: v: "${n} = \"${v}\"") config)
      );
    in pkgs.writeShellScriptBin "retroarch-${name}" ''
    #!/usr/bin/env bash
    exec "${lib.getExe core}" -v --appendconfig="${configFile}" "$1"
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
