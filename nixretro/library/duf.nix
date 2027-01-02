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
  options.nixretro.library.dufs = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 80;
    };
  };

  config =
    let
      user = cfg.library.user;
      group = cfg.library.group;
    in
    lib.mkIf cfg.library.dufs.enable {
      services.dufs = {
        enable = true;

        bindAddresses = [
          "0.0.0.0"
        ];
        port = cfg.library.dufs.port;
        openFirewall = true;

        inherit user group;

        settings = {
          allow-delete = true;
          allow-upload = true;
          allow-search = true;
        };

        servePath = cfg.library.path;
        environmentFile = "/run/dufs.env";
      };

      # Generate the environment file before starting Dufs.
      systemd.services.nixretro-dufs-env = {
        description = "Generate Dufs environment file";

        serviceConfig = {
          Type = "oneshot";
          UMask = "0077";
        };

        script = ''
          set -euo pipefail

          password="${secrets.toShellValue cfg.library.password}"

          # Create a private temporary file and atomically replace the target.
          tmp="$(${pkgs.coreutils}/bin/mktemp /run/dufs.env.XXXXXX)"
          trap '${pkgs.coreutils}/bin/rm -f "$tmp"' EXIT

          printf 'DUFS_AUTH=%s:%s@/:rw\n' \
            "${user}" \
            "$password" > "$tmp"

          ${pkgs.coreutils}/bin/chown root:root "$tmp"
          ${pkgs.coreutils}/bin/chmod 0600 "$tmp"
          ${pkgs.coreutils}/bin/mv -f "$tmp" /run/dufs.env

          trap - EXIT
        '';
      };

      # Ensure the environment file is generated before Dufs starts.
      systemd.services.dufs = {
        requires = [ "dufs-env.service" ];
        after = [ "dufs-env.service" ];
      };
    };
}
