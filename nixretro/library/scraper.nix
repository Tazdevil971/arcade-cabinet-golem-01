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
  consts = import ../common/constants.nix;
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

    group = mkOption {
      type = types.nonEmptyStr;
      default = "scraper";
    };

    threads = mkOption {
      type = types.ints.unsigned;
      default = 3;
    };

    settle-timeout = mkOption {
      type = types.float;
      default = 5.0;
    };
  };

  config =
    let
      user = library.scraper.user;
      group = library.scraper.group;
      libraryGroup = library.group;

      mediaDir = "/var/lib/scraper-media";

      skyscraperConfigToFile = config: pkgs.writeText "skyscraper.ini" (generators.toINI { } config);

      scraperConfig =
        if frontend.variant == consts.fe-pegasus then
          # Scraper config for the pegasus frontend
          {
            settle_timeout = library.scraper.settle-timeout;
            skyscraper_exe = getExe pkgs.skyscraper;
            skyscraper_config = skyscraperConfigToFile {
              main = {
                frontend = "pegasus";
                threads = library.scraper.threads;
                mediaFolder = mediaDir;
              };
            };
            platforms = mergeAttrsList (
              consoles.forEach (console: {
                ${console} =
                  let
                    launcher = getExe software.internal."${console}-launcher";
                  in
                  {
                    path = "${library.path}/${console}";
                    sources = consoles.sourcesFor console;
                    command = "${launcher} {file.path}";
                    game_list_path = "${frontend.pegasus.internal.metadata-path}/skyscraper-${console}.metadata.pegasus.txt";
                  };
              })
            );
          }
        else
          abort "Unsupported frontend by the scraper";

      scraper = pkgs.golem.skyscraper-watcher.withConfig scraperConfig;
    in
    lib.mkIf library.scraper.enable {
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

          ExecStart = getExe scraper;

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
