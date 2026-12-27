{ lib, config, ... }:
with config.nixretro;
let
  secrets = import ./utils/secrets.nix { inherit lib; };
  consoles = import ./utils/consoles.nix { inherit lib; };
in
{
  imports = [
    ./library/duf.nix
    ./library/samba.nix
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
      type = lib.types.path;
      default = "/srv/Library";
    };
  };

  config =
    let
      user = library.user;
      group = library.group;
    in
    {
      users.groups.${group} = { };
      users.users.${user} = {
        isSystemUser = true;
        inherit group;
      };

      systemd.tmpfiles.rules = [
        # Create root library, owned by root so nobody can modify it
        "d ${library.path} 0755 root root - -"
        # Then create a subfolder for each console type
      ]
      ++ (consoles.forEach (console: "d ${library.path}/${console} 0700 ${user} ${group} - -"));
    };
}
