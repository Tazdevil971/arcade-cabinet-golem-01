{
  lib,
  config,
  pkgs,
  ...
}:
with lib;
{
  options.nixretro.software.internal =
    let
      retroarch-config = { inherit (config.nixretro.video.internal) width height rate; };
    in
    {
      emu-snes = mkOption {
        type = types.package;
        default = (pkgs.retroarch-golem.snes retroarch-config);
        internal = true;
      };
    };
}
