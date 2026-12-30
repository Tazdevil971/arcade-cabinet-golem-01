{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.nixretro;

  consts = import ../common/constants.nix;
  generators = import ../common/generators.nix {
    inherit lib;
  };

  user = cfg.frontend.user;
  group = cfg.frontend.group;
  libraryGroup = cfg.library.group;

  metadataDir = "/var/lib/pegasus-frontend-metadata";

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

  settingsFile = pkgs.writeText "settings.txt" (generators.toPegasusSettings pegasusSettings);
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

  config = lib.mkIf (cfg.frontend.variant == consts.fe-pegasus) {

    nixretro.frontend.pegasus.internal.metadata-path = metadataDir;

    users.users.${user} = {
      extraGroups = [
        "video"
        "audio"
        "input"
      ];
      linger = true;
    };

    systemd.services.pegasus-frontend = {
      description = "Pegasus emulator frontend (KMS kiosk)";

      # This is a standalone KMS application, not a desktop-session
      # application. Start it as part of the normal multi-user boot.
      wantedBy = [ "multi-user.target" ];

      environment = {
        # Pegasus resolves its configuration directory as:
        # $XDG_CONFIG_HOME/pegasus-frontend/
        XDG_CONFIG_HOME = "/var/lib";
        XDG_CACHE_HOME = "/var/cache/pegasus-frontend";
        XDG_RUNTIME_DIR = "/run/pegasus-frontend";

        # Pipewire config
        # This is set by a wrapper script
        # PIPEWIRE_RUNTIME_DIR = ...;
        # PIPEWIRE_REMOTE = ...;

        # Now set variables that should be used by individual launchers
        # these get passed down when launchers get spawned
        RETROARCH_CONFIG_FILE = "/var/lib/pegasus-frontend/retroarch.cfg";

        GAME_CONFIG_HOME = "/var/lib/pegasus-frontend";
        GAME_CACHE_HOME = "/var/cache/pegasus-frontend";
        GAME_RUNTIME_DIR = "/run/pegasus-frontend";
      };

      serviceConfig = {
        User = user;
        Group = group;

        StateDirectory = "pegasus-frontend";
        StateDirectoryMode = "0700";

        CacheDirectory = "pegasus-frontend";
        CacheDirectoryMode = "0700";

        RuntimeDirectory = "pegasus-frontend";
        RuntimeDirectoryMode = "0700";

        # Ensure Pegasus' configuration symlinks exist before launch.
        ExecStartPre = pkgs.writeShellScript "pegasus-frontend-pre" ''
          ${pkgs.coreutils}/bin/touch "$STATE_DIRECTORY/retroarch.cfg"
          ${pkgs.coreutils}/bin/mkdir "$STATE_DIRECTORY/cache"
            
          ${pkgs.coreutils}/bin/ln -sfnT \
            ${metadataDir} "$STATE_DIRECTORY/metafiles"

          ${pkgs.coreutils}/bin/ln -sfnT \
            ${settingsFile} "$STATE_DIRECTORY/settings.txt"
        '';

        ExecStart = pkgs.writeShellScript "pegasus-frontend-start" ''
          # Audio needs to be set dynamically, so set it here
          export PIPEWIRE_RUNTIME_DIR="/run/user/$(${pkgs.coreutils}/bin/id -u)"
          export PIPEWIRE_REMOTE="pipewire-0"
            
          ${lib.getExe pkgs.golem.pegasus-frontend-kms} \
            --kiosk \
            --disable-gamepad-autoconfig
        '';

        Restart = "on-failure";
        RestartSec = "5s";
      };
    };

    systemd.tmpfiles.rules = [
      # Shared metadata directory. Setgid makes new entries inherit the library group.
      "d ${metadataDir} 2770 ${user} ${libraryGroup} - -"
    ];
  };
}
