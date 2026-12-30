{ lib, config, ... }:
with lib;
with config.nixretro;
let
  consts = import ./common/constants.nix;
in
{
  imports = [
    ./frontend/pegasus.nix
  ];

  options.nixretro.frontend = {
    enable = mkOption {
      type = types.bool;
      default = true;
    };

    user = mkOption {
      type = types.nonEmptyStr;
      default = "frontend";
    };

    group = mkOption {
      type = types.nonEmptyStr;
      default = "frontend";
    };

    variant = mkOption {
      type = types.enum [
        consts.fe-pegasus
      ];
      default = consts.fe-pegasus;
    };
  };

  config =
    let
      user = frontend.user;
      group = frontend.group;
    in
    {
      users.groups.${group} = { };
      users.users.${user} = {
        isSystemUser = true;
        inherit group;

        extraGroups = [
          # Access to the game library
          library.group
        ];
      };
    };
}
