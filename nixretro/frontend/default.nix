{ lib, config, ... }:
let
  cfg = config.nixretro;
  consts = import ../common/constants.nix;
in
{
  imports = [
    ./pegasus.nix
  ];

  options.nixretro.frontend = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
    };

    user = lib.mkOption {
      type = lib.types.nonEmptyStr;
      default = "frontend";
    };

    group = lib.mkOption {
      type = lib.types.nonEmptyStr;
      default = "frontend";
    };

    variant = lib.mkOption {
      type = lib.types.enum [
        consts.fe-pegasus
      ];
      default = consts.fe-pegasus;
    };
  };

  config =
    let
      user = cfg.frontend.user;
      group = cfg.frontend.group;
    in
    {
      users.groups.${group} = { };
      users.users.${user} = {
        isSystemUser = true;
        inherit group;

        extraGroups = [
          "video"
          "audio"
          "input"

          # Access to the game library
          cfg.library.group
        ];

        # Add lingering for audio startup
        linger = true;
      };
    };
}
