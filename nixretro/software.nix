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
      snes-launcher = mkOption {
        type = types.package;
        default = (pkgs.retroarch-golem.snes-launcher retroarch-config);
        internal = true;
      };
    };
}
