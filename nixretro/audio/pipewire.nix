{ config, lib, ... }:
let
  cfg = config.nixretro;
in
lib.mkIf (cfg.audio.enable) {
  security.rtkit.enable = true;

  # socketActivation = false means nothing wants pipewire.socket, and
  # wireplumber is only WantedBy=pipewire.service, so enable the daemon
  # itself here; wireplumber follows it.
  systemd.user.services = {
    pipewire.wantedBy = [ "default.target" ];
    # pipewire-pulse.wantedBy = [ "default.target" ];
  };

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    # pulse.enable = true;

    socketActivation = false;

    wireplumber.extraConfig."10-sink-default" = {
      "monitor.alsa.rules" = [
        {
          matches = [
            {
              "node.name" = config.nixretro.audio.internal.output-sink-name;
            }
          ];

          actions.update-props = {
            # Prefer the PCM5102A over other available audio outputs.
            "priority.session" = 2000;
          };
        }
      ];
    };
  };
}
