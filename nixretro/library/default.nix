{ lib, config, ... }:
let
  cfg = config.nixretro;
  secrets = import ../common/secrets.nix { inherit lib; };
  consoles = import ../common/consoles.nix { inherit lib; };
in
{
  imports = [
    ./duf.nix
    ./samba.nix
    ./usb.nix
    ./skyscraper.nix
  ];

  options.nixretro.library = {
    user = lib.mkOption {
      type = lib.types.nonEmptyStr;
      default = "gameshare";
    };

    group = lib.mkOption {
      type = lib.types.nonEmptyStr;
      default = "gameshare";
    };

    password = secrets.mkSecretOption {
      type = lib.types.nonEmptyStr;
      default = "emet";
    };

    path = lib.mkOption {
      type = lib.types.nonEmptyStr;
      default = "/srv/Library";
    };
  };

  config =
    let
      user = cfg.library.user;
      group = cfg.library.group;
      path = cfg.library.path;
    in
    {
      users.groups.${group} = { };
      users.users.${user} = {
        isSystemUser = true;
        inherit group;
      };

      systemd.tmpfiles.rules = [
        # Create root library, owned by root so nobody can modify it
        "d ${path} 0755 root root - -"
        # Then create a subfolder for each console type
      ]
      ++ (consoles.forEach (console: "d ${path}/${console} 2750 ${user} ${group} - -"));
    };
}
