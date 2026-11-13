{ pkgs, ... }:
let
  gameShare = "/srv/Games";
in
{
  users.groups.gameshare = { };
  users.users.gameshare = {
    isSystemUser = true;
    group = "gameshare";
  };

  services.samba = {
    enable = true;
    package = pkgs.samba4Full;
    openFirewall = true;

    settings = {
      global = {
        workgroup = "WORKGROUP";
        "server string" = "Golem Game Share";
        "netbios name" = "GOLEM";
        security = "user";
        "map to guest" = "never";
      };

      Games = {
        path = gameShare;
        browseable = "yes";
        "read only" = "no";
        "guest ok" = "no";

        "valid users" = "gameshare";

        "force user" = "gameshare";
        "force group" = "gameshare";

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

  # Directory permissions
  systemd.tmpfiles.rules = [
    "d ${gameShare} 0775 gameshare gameshare - -"
  ];

  system.activationScripts = {
    init_smbpasswd.text =
      let
        password = "emet";
      in
      ''
        /run/current-system/sw/bin/printf "${password}\n${password}\n" | /run/current-system/sw/bin/smbpasswd -sa gameshare
      '';
  };
}
