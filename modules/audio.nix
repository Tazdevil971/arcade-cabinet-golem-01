{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  i2s-pcm5102a = "I2S-PCM5102A";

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
  modeOutputSink = {
    ${i2s-pcm5102a} = "alsa_output.platform-sound.stereo-fallback";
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
      type = types.enum [ i2s-pcm5102a ];
      default = i2s-pcm5102a;
    };

    # Virtual sink applications should play into.
    sinkName = mkOption {
      type = types.str;
      default = "limited_output";
    };

    # Hardware sink the limiter feeds. Set explicitly to override the mode.
    outputSink = mkOption {
      type = types.str;
      default = modeOutputSink.${cfg.mode};
    };

    # Limiter ceiling, in dBFS.
    limitDb = mkOption {
      type = types.float;
      default = -12.0;
    };

    # Make it impossible for audio to leak to the Pi's onboard jack.
    disablePiJack = mkOption {
      type = types.bool;
      default = true;
    };

    # User whose session runs PipeWire (it runs as user units).
    user = mkOption {
      type = types.str;
      default = "davide";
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

          # PipeWire and WirePlumber run as *user* units. Without lingering the
          # whole audio graph dies when the ssh session closes.
          users.users.${cfg.user}.linger = true;

          # socketActivation = false means nothing wants pipewire.socket, and
          # wireplumber is only WantedBy=pipewire.service, so enable the daemon
          # itself here; wireplumber follows it.
          systemd.user.services.pipewire.wantedBy = [ "default.target" ];

          services.pipewire = {
            enable = true;
            alsa.enable = true;
            alsa.support32Bit = true;

            socketActivation = false;

            # Install the SWH LADSPA plugin collection. LADSPA_PATH is exported
            # on the pipewire unit environment by the NixOS module.
            extraLadspaPackages = [ pkgs.ladspaPlugins ];

            extraConfig.pipewire."20-limited-output" = {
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
                            "Limit (dB)" = cfg.limitDb;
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
                      "node.name" = cfg.sinkName;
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
                      "node.name" = "${cfg.sinkName}_to_pcm5102a";
                      "node.passive" = true;
                      "node.dont-fallback" = true;
                      "target.object" = cfg.outputSink;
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

        (lib.mkIf cfg.disablePiJack {
          # The bcm2835 Headphones card is a permanently available "wrong
          # output". Kill it twice: the driver never loads, and WirePlumber
          # picks the "off" profile for that card anyway.
          boot.blacklistedKernelModules = [ "snd_bcm2835" ];

          services.pipewire.wireplumber.extraConfig."52-pi-jack-off" = {
            "device.profile.priority.rules" = [
              {
                matches = [
                  {
                    "device.name" = "~alsa_card.*mailbox.*";
                  }
                ];
                actions.update-props.priorities = [ "off" ];
              }
            ];
          };
        })

        (lib.mkIf (audio.mode == i2s-pcm5102a) {
          # Bring in custom device overlays
          nixpkgs.overlays = [
            (final: prev: {
              raspberrypifw = prev.raspberrypifw.overrideAttrs (old: {
                nativeBuildInputs =
                  (old.nativeBuildInputs or [ ]) ++ [ final.buildPackages.dtc ];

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
      ]
    );
}
