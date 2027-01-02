{
  config,
  description,
  execPre ? null,
  exec,
}:
let
  cfg = config.nixretro;
  user = cfg.frontend.user;
  group = cfg.frontend.group;
in
{
  inherit description;

  # This is a standalone KMS application, not a desktop-session
  # application. Start it as part of the normal multi-user boot.
  wantedBy = [ "multi-user.target" ];

  preStart = execPre;
  script = ''
    # Setup required XDG variables
    export XDG_STATE_HOME=$STATE_DIRECTORY
    export XDG_CACHE_HOME=$CACHE_DIRECTORY
    export XDG_RUNTIME_DIR=$RUNTIME_DIRECTORY
    # NOTE: Config is in state, because many application forget what config and state mean
    export XDG_CONFIG_HOME=$STATE_DIRECTORY

    # Now setup audio variables
    export PIPEWIRE_RUNTIME_DIR="/run/user/$(id -u)"
    export PIPEWIRE_REMOTE="pipewire-0"

    ${exec}
  '';

  serviceConfig = {
    User = user;
    Group = group;

    StateDirectory = "frontend";
    StateDirectoryMode = "0700";

    CacheDirectory = "frontend";
    CacheDirectoryMode = "0700";

    RuntimeDirectory = "frontend";
    RuntimeDirectoryMode = "0700";

    Restart = "on-failure";
    RestartSec = "5s";
  };
}
