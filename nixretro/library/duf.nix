{
  config,
  pkgs,
  lib,
  options,
  ...
}:
with config.nixretro;
let
  secrets = import ../utils/secrets.nix { inherit lib; };
in
{
  options.nixretro.library.dufs = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 80;
    };
  };

  config = lib.mkIf library.dufs.enable {
    services.dufs = {
      enable = true;

      bindAddresses = [
        "0.0.0.0"
      ];
      port = library.dufs.port;
      openFirewall = true;

      group = library.group;
      user = library.user;

      settings = {
        allow-delete = true;
        allow-upload = true;
        allow-search = true;
      };

      servePath = library.path;
      environmentFile = "/run/dufs.env";
    };

    # Generate the environment file before starting Dufs.
    systemd.services.dufs-env =
      let
        # Agenix uses a systemd service when sysusers or userborn
        # is enabled; otherwise it uses NixOS activation scripts.
        agenixUsesSystemd =
          options.systemd ? sysusers
          && (
            config.systemd.sysusers.enable || (options.services ? userborn && config.services.userborn.enable)
          );
      in
      {
        description = "Generate Dufs environment file";

        after = lib.optionals agenixUsesSystemd [
          "agenix-install-secrets.service"
        ];

        requires = lib.optionals agenixUsesSystemd [
          "agenix-install-secrets.service"
        ];

        serviceConfig = {
          Type = "oneshot";
          UMask = "0077";
        };

        script = ''
          set -euo pipefail

          # Create a private temporary file and atomically replace the target.
          tmp="$(${pkgs.coreutils}/bin/mktemp /run/dufs.env.XXXXXX)"
          trap '${pkgs.coreutils}/bin/rm -f "$tmp"' EXIT

          printf 'DUFS_AUTH=%s:%s@/:rw\n' \
            "${library.user}" \
            "${secrets.toShellValue library.password}" > "$tmp"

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
