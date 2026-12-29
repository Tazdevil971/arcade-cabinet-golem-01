{ config, lib, ... }:
with config.nixretro;
let
  consts = import common/constants.nix;

  output-sink-names =
    let
      i2s-pcm5102a-output = "alsa_output.platform-sound.stereo-fallback";
    in
    {
      ${i2s-pcm5102a} = i2s-pcm5102a-output;
      ${i2s-pcm5102a-balatro} = i2s-pcm5102a-output;
    };
in
lib.mkIf (audio.enable) {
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
