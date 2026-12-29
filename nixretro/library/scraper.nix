{
  config,
  pkgs,
  lib,
  ...
}:
with lib;
with config.nixretro;
let
  consoles = import ../common/consoles.nix { inherit lib; };
in
{
  options.nixretro.library.scraper = {
    enable = mkOption {
      type = types.bool;
      default = false;
    };

    user = mkOption {
      type = types.nonEmptyStr;
      default = "scraper";
    };

    dbPath = mkOption {
      type = types.path;
      default = "/var/lib/scraper";
    };

    threads = mkOption {
      type = types.ints.unsigned;
      default = 3;
    };

    settleTimeout = mkOption {
      type = types.float;
      default = 5.0;
    };
  };

  config =
    let
      user = library.scraper.user;
      group = library.group;

      gameListFolder = library.gameListPath;
      dbFolder = library.scraper.dbPath;

      skyscraperConfig = {
        main = {
          frontend = "pegasus";
          threads = library.scraper.threads;
          inherit gameListFolder;
        };
      };

      skyscraperConfigFile = pkgs.writeText "skyscraper.ini" (generators.toINI { } skyscraperConfig);

      scraperConfig = {
        settle_timeout = library.scraper.settleTimeout;
        skyscraper_exe = getExe pkgs.skyscraper;
        skyscraper_config = skyscraperConfigFile;
        platforms = mergeAttrsList (
          consoles.forEach (console: {
            ${console} = {
              path = "${config.nixretro.library.path}/${console}";
              sources = consoles.sourcesFor console;
              command = getExe config.nixretro.software.internal."${console}-launcher";
            };
          })
        );
      };

      scraper = pkgs.golem.skyscraper-watcher.withConfig scraperConfig;

    in
    lib.mkIf library.scraper.enable {
      users.users.${user} = {
        isSystemUser = true;
        inherit group;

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

        environment = {
          # Skyscraper insists on having an home, put it here
          HOME = dbFolder;
        };

        serviceConfig = {
          User = user;
          Group = group;

          StateDirectory = "scraper";

          ExecStart = getExe scraper;

          Restart = "on-failure";
          RestartSec = "5s";
        };
      };

      systemd.tmpfiles.rules = [
        "d ${dbFolder}    0700 ${user} ${group} - -"
      ];
    };
}
