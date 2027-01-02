{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.nixretro;
  secrets = import ../common/secrets.nix { inherit lib; };
in
{
  options.nixretro.library.samba = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
    };

    name = lib.mkOption {
      type = lib.types.str;
      default = "Library";
    };

    setup-samba = lib.mkOption {
      type = lib.types.bool;
      default = false;
    };
  };

  config =
    let
      user = cfg.library.user;
      group = cfg.library.group;
    in
    lib.mkMerge [
      (lib.mkIf cfg.library.samba.enable {
        services.samba.settings.${cfg.library.samba.name} = {
          path = cfg.library.path;
          browseable = "yes";
          "read only" = "no";
          "guest ok" = "no";

          "valid users" = user;

          "force user" = user;
          "force group" = group;

          "create mask" = "0664";
          "directory mask" = "0775";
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

              password="${secrets.toShellValue cfg.library.password}"

              printf '%s\n%s' \
                "$password" \
                | ${lib.getExe' sambaPkg "smbpasswd"} -sa ${user}
            '';
          };
      })
      (lib.mkIf (cfg.library.samba.enable && cfg.library.samba.setup-samba) {
        services.samba = {
          enable = true;
          package = pkgs.samba4Full;
          openFirewall = true;

          settings = {
            global = {
              workgroup = "WORKGROUP";
              "server string" = "Nixretro";
              "netbios name" = "Nixretro";
              security = "user";
              "map to guest" = "never";
            };
          };
        };

        # Windows WS-Discovery
        services.samba-wsdd = {
          enable = true;
          openFirewall = true;
        };
      })
    ];
}
