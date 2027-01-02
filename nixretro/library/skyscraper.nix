{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.nixretro;
  consoles = import ../common/consoles.nix { inherit lib; };
  consts = import ../common/constants.nix;
  nixretroPkgs = import ../pkgs { inherit pkgs; };
in
{
  options.nixretro.library.skyscraper = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
    };

    user = lib.mkOption {
      type = lib.types.nonEmptyStr;
      default = "skyscraper";
    };

    group = lib.mkOption {
      type = lib.types.nonEmptyStr;
      default = "skyscraper";
    };

    threads = lib.mkOption {
      type = lib.types.ints.unsigned;
      default = 3;
    };

    settle-timeout = lib.mkOption {
      type = lib.types.float;
      default = 5.0;
    };
  };

  config =
    let
      user = cfg.library.skyscraper.user;
      group = cfg.library.skyscraper.group;
      libraryGroup = cfg.library.group;

      mediaDir = "/var/lib/skyscraper-media";

      skyscraperConfigToFile = config: pkgs.writeText "skyscraper.ini" (lib.generators.toINI { } config);

      scraperConfig =
        if cfg.frontend.variant == consts.fe-pegasus then
          # Scraper config for the pegasus frontend
          {
            settle_timeout = cfg.library.skyscraper.settle-timeout;
            skyscraper_exe = lib.getExe pkgs.skyscraper;
            skyscraper_config = skyscraperConfigToFile {
              main = {
                frontend = "pegasus";
                threads = cfg.library.skyscraper.threads;
                mediaFolder = mediaDir;
              };
            };
            platforms = lib.mergeAttrsList (
              consoles.forEach (console: {
                ${console} =
                  let
                    launcher = lib.getExe cfg.software.internal."${console}-launcher";
                  in
                  {
                    path = "${cfg.library.path}/${console}";
                    sources = consoles.sourcesFor console;
                    command = "${launcher} {file.path}";
                    game_list_path = "${cfg.frontend.pegasus.internal.metadata-path}/skyscraper-${console}.metadata.pegasus.txt";
                  };
              })
            );
          }
        else
          abort "Unsupported frontend by the scraper";

      scraper = nixretroPkgs.skyscraper-watcher.withConfig scraperConfig;
    in
    lib.mkIf cfg.library.skyscraper.enable {
      users.groups.${group} = { };
      users.users.${user} = {
        isSystemUser = true;
        inherit group;

        extraGroups = [
          # Access to the game library
          libraryGroup
        ];

        # This is for debugging purposes
        packages = [
          pkgs.skyscraper
        ];
      };

      systemd.services.skyscraper-watcher = {
        description = "Watch ROMs and automatically scrape changes";

        wantedBy = [ "multi-user.target" ];
        wants = [ "network-online.target" ];
        after = [ "network-online.target" ];

        # Skyscraper insists on having an home, point it to the state directory
        environment.HOME = "/var/lib/scraper";

        serviceConfig = {
          User = user;
          Group = group;

          StateDirectory = "scraper";
          StateDirectoryMode = "0700";

          ExecStart = lib.getExe scraper;

          Restart = "on-failure";
          RestartSec = "5s";
        };
      };

      systemd.tmpfiles.rules = [
        # Make the media folder accessible to all library allowed users
        "d ${mediaDir} 2750 ${user} ${libraryGroup} - -"
      ];
    };
}
