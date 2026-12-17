{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  i2s-pcm5102a = "I2S-PCM5102A";
  i2s-pcm5102a-balatro = "balatro";

  # Hardware ALSA sink node each mode produces, i.e. what filter-chain's
  # playback stream must be pointed at.
  #
  # The PCM5102A overlay adds the simple-audio-card at the device-tree root,
  # so the platform device is /sys/devices/platform/sound and PipeWire names
  # its sink alsa_output.platform-sound.<profile>. Note that the Pi's own jack
  # is alsa_output.platform-<addr>.mailbox.stereo-fallback ("bcm2835
  # Headphones") -- pointing at that one silently sends audio to the jack.
  #
  # Verify on the Pi with: pw-cli ls Node | grep -B8 'media.class = "Audio/Sink"'
  output-sink-names =
    let
      i2s-pcm5102a-output = "alsa_output.platform-sound.stereo-fallback";
    in
    {
      ${i2s-pcm5102a} = i2s-pcm5102a-output;
      ${i2s-pcm5102a-balatro} = i2s-pcm5102a-output;
    };

  cfg = config.nixretro.audio;
in
{
  options.nixretro.audio = {
    enable = mkOption {
      type = types.bool;
      default = false;
    };

    mode = mkOption {
      type = types.enum [
        i2s-pcm5102a
        i2s-pcm5102a-balatro
      ];
      default = i2s-pcm5102a;
    };

    # Limiter ceiling, in dBFS.
    limit-db = mkOption {
      type = types.float;
      default = -12.0;
    };
  };

  config =
    with config.nixretro;
    lib.mkIf audio.enable (
      lib.mkMerge [
        {
          # Audio utilities for testing.
          environment.systemPackages = with pkgs; [
            alsa-utils
          ];

          security.rtkit.enable = true;

          # socketActivation = false means nothing wants pipewire.socket, and
          # wireplumber is only WantedBy=pipewire.service, so enable the daemon
          # itself here; wireplumber follows it.
          systemd.user.services = {
            pipewire = {
              wantedBy = [ "default.target" ];
              environment.SPA_PLUGIN_DIR = "${config.services.pipewire.package}/lib/spa-0.2";
            };

            pipewire-pulse.wantedBy = [ "default.target" ];
          };

          services.pipewire = {
            enable = true;
            alsa.enable = true;
            alsa.support32Bit = true;
            pulse.enable = true;

            socketActivation = false;

            # Install the SWH LADSPA plugin collection. LADSPA_PATH is exported
            # on the pipewire unit environment by the NixOS module.
            extraLadspaPackages = [ pkgs.ladspaPlugins ];

            extraConfig.pipewire."20-limited-output" = {
              "context.spa-libs" = {
                "^filter\\.graph$" =
                  "filter-graph/libspa-filter-graph";
              
                "^filter\\.graph\\.plugin\\.ladspa$" =
                  "filter-graph/libspa-filter-graph-plugin-ladspa";
              };

              "context.modules" = [
                {
                  name = "libpipewire-module-filter-chain";
                  args = {
                    "node.description" = "Limited Output - PCM5102A";
                    "media.name" = "Limited Output";

                    "filter.graph" = {
                      nodes = [
                        {
                          type = "ladspa";
                          name = "limiter";
                          plugin = "fast_lookahead_limiter_1913";
                          label = "fastLookaheadLimiter";

                          control = {
                            "Input gain (dB)" = 0.0;
                            "Limit (dB)" = cfg.limit-db;
                            "Release time (s)" = 0.25;
                          };
                        }
                      ];

                      # fast_lookahead_limiter_1913 is a stereo plugin: it
                      # really does expose Input 1/2 and Output 1/2.
                      inputs = [
                        "limiter:Input 1"
                        "limiter:Input 2"
                      ];

                      outputs = [
                        "limiter:Output 1"
                        "limiter:Output 2"
                      ];
                    };

                    # Applications connect to this virtual sink. Outranks the
                    # hardware sinks (priority.session = 1000) so WirePlumber
                    # picks it as the default sink deterministically instead of
                    # relying on restored state.
                    "capture.props" = {
                      "node.name" = "limited_output";
                      "node.description" = "Limited Output";
                      "media.class" = "Audio/Sink";
                      "audio.channels" = 2;
                      "audio.position" = [
                        "FL"
                        "FR"
                      ];
                      "priority.session" = 2000;
                    };

                    # The processed audio goes to your physical DAC. If that
                    # node ever disappears, fail loudly rather than falling back
                    # to some other sink (like the Pi jack).
                    "playback.props" = {
                      "node.name" = "limited_output_to_pcm5102a";
                      "node.passive" = true;
                      "node.dont-fallback" = true;
                      "target.object" = output-sink-names.${cfg.mode};
                      "audio.channels" = 2;
                      "audio.position" = [
                        "FL"
                        "FR"
                      ];
                    };
                  };
                }
              ];
            };
          };

          # A plain value here has priority 100, so it *replaces* nixos-hardware's
          # `mkDefault [ "audio=on" ]` (priority 1000). That is intentional: the
          # onboard jack is disabled below. (Note `mkAfter` would not append --
          # it only sorts definitions that already survived the priority merge.)
          hardware.raspberry-pi.configtxt.settings.all.dtparam = [
            "i2s=on"
          ];
        }

        (lib.mkIf (audio.mode == i2s-pcm5102a || audio.mode == i2s-pcm5102a-balatro) {
          # Bring in custom device overlays
          nixpkgs.overlays = [
            (final: prev: {
              raspberrypifw = prev.raspberrypifw.overrideAttrs (old: {
                nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ final.buildPackages.dtc ];

                installPhase = (old.installPhase or "") + ''
                  install -d "$out/share/raspberrypi/boot/overlays"

                  ${final.buildPackages.dtc}/bin/dtc \
                    -@ \
                    -I dts \
                    -O dtb \
                    -o "$out/share/raspberrypi/boot/overlays/pcm5102a.dtbo" \
                    ${./audio/pcm5102a.dts}
                '';
              });
            })
          ];

          hardware.raspberry-pi.configtxt.deviceTreeOverlays.all = lib.mkAfter [
            {
              pcm5102a = { };
            }
          ];
        })

        (lib.mkIf (audio.mode == i2s-pcm5102a-balatro) {
          systemd.services.gpio17-high =
            let
              # Python environment with libgpiod bindings
              gpio-python = pkgs.python3.withPackages (ps: [
                ps.gpiod
              ]);

              # Python GPIO control script
              gpio-script = pkgs.writeText "gpio17-high.py" ''
                import signal
                import gpiod
                from gpiod.line import Direction, Value

                CHIP = "/dev/gpiochip0"
                GPIO17 = 17

                print("Setting GPIO17 to OUTPUT HIGH")

                # Request GPIO17 as an output, initially HIGH
                request = gpiod.request_lines(
                    CHIP,
                    consumer="gpio17-high",
                    config={
                        GPIO17: gpiod.LineSettings(
                            direction=Direction.OUTPUT,
                            output_value=Value.ACTIVE
                        )
                    },
                )

                print("GPIO17 is now HIGH")

                # Keep the GPIO request alive.
                # Releasing it would release control of the GPIO line.
                try:
                    while True:
                        signal.pause()
                finally:
                    request.release()
              '';
            in
            {
              description = "Set Raspberry Pi GPIO17 HIGH";

              wantedBy = [ "multi-user.target" ];
              after = [ "systemd-udev-settle.service" ];

              serviceConfig = {
                Type = "simple";
                ExecStart = "${gpio-python}/bin/python ${gpio-script}";
                Restart = "on-failure";
                RestartSec = "2";
              };
            };
        })
      ]
    );
}
