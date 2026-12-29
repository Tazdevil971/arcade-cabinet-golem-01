{
  config,
  pkgs,
  lib,
  ...
}:
with config.nixretro;
let
  secrets = import ../common/secrets.nix { inherit lib; };
in
{
  options.nixretro.library.samba = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
    };

    name = lib.mkOption {
      type = lib.types.str;
      default = "Nixretro";
    };
  };

  config = lib.mkIf library.samba.enable {
    services.samba = {
      enable = true;
      package = pkgs.samba4Full;
      openFirewall = true;

      settings = {
        global = {
          workgroup = "WORKGROUP";
          "server string" = "${library.samba.name} library";
          "netbios name" = library.samba.name;
          security = "user";
          "map to guest" = "never";
        };

        Library = {
          path = library.path;
          browseable = "yes";
          "read only" = "no";
          "guest ok" = "no";

          "valid users" = library.user;

          "force user" = library.user;
          "force group" = library.group;

          "create mask" = "0664";
          "directory mask" = "0775";
        };
      };
    };

    # Windows WS-Discovery
    services.samba-wsdd = {
      enable = true;
      openFirewall = true;
    };

    # Oneshot set samba password
    systemd.services.nixretro-samba-password =
      let
        sambaPkg = config.services.samba.package;
      in
      {
        description = "Setup Samba password";

        serviceConfig = {
          Type = "oneshot";
        };

        script = ''
          set -euo pipefail

          password="${secrets.toShellValue library.password}"

          printf '%s\n%s' \
            "$password" \
            | ${lib.getExe' sambaPkg "smbpasswd"} -sa ${library.user}
        '';
      };
  };
}
