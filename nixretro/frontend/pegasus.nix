{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.nixretro;

  nixretroPkgs = import ../pkgs { inherit pkgs; };
  consts = import ../common/constants.nix;
  mkFrontendService = import ./mk-frontend-service.nix;
in
{
  options.nixretro.frontend.pegasus = {
    internal = {
      metadata-path = lib.mkOption {
        type = lib.types.str;
        internal = true;
      };
    };
  };

  config =
    let
      toPegasusSettings =
        settings:
        let
          valueToString = value: if lib.isBool value then if value then "yes" else "no" else toString value;

          flatten =
            prefix: value:
            if lib.isAttrs value then
              lib.concatLists (
                map (
                  name:
                  let
                    key = if prefix == "" then name else "${prefix}.${name}";
                  in
                  flatten key value.${name}
                ) (lib.attrNames value)
              )
            else
              [ "${prefix}: ${valueToString value}" ];

          lines = flatten "" settings;
        in
        assert lib.isAttrs settings;
        if lines == [ ] then "" else lib.concatStringsSep "\n" lines + "\n";

      user = cfg.frontend.user;
      libraryGroup = cfg.library.group;

      metadataDir = "/var/lib/pegasus-fe-metadata";

      pegasusSettings = {
        # All metadata is supplied by our scraper.
        providers.es2.enabled = false;
        providers.gog.enabled = false;
        providers.launchbox.enabled = false;
        providers.logiqx.enabled = false;
        providers.lutris.enabled = false;
        providers.playnite.enabled = false;
        providers.skraper.enabled = false;
        providers.steam.enabled = false;
      };

      settingsFile = pkgs.writeText "settings.txt" (toPegasusSettings pegasusSettings);
    in
    lib.mkIf (cfg.frontend.variant == consts.fe-pegasus) {

      nixretro.frontend.pegasus.internal.metadata-path = metadataDir;

      systemd.tmpfiles.rules = [
        # Shared metadata directory. Setgid makes new entries inherit the library group.
        "d ${metadataDir} 2770 ${user} ${libraryGroup} - -"
      ];

      systemd.services.fronted = mkFrontendService {
        inherit config;

        description = "Pegasus emulator frontend (KMS kiosk)";

        execPre = ''
          # Make sure the retroarch config exists
          ${pkgs.coreutils}/bin/touch "$STATE_DIRECTORY/retroarch.cfg"

          # Symlink metafiles to shared directory
          ${pkgs.coreutils}/bin/ln -sfnT \
            ${metadataDir} "$STATE_DIRECTORY/metafiles"

          # Install declarative settings
          ${pkgs.coreutils}/bin/ln -sfnT \
            ${settingsFile} "$STATE_DIRECTORY/settings.txt"
        '';

        exec = ''
          ${lib.getExe nixretroPkgs.pegasus-frontend-kms} \
            --kiosk \
            --disable-gamepad-autoconfig
        '';
      };
    };
}
