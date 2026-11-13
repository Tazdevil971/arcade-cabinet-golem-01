{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  i2s-pcm5102a = "I2S-PCM5102A";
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
          services.pipewire = {
            enable = true;
            alsa.enable = true;
            alsa.support32Bit = true;

            socketActivation = false;

            # Install the SWH LADSPA plugin collection.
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
                            "Limit (dB)" = -12.0;
                            "Release time (s)" = 0.25;
                          };
                        }
                      ];

                      inputs = [
                        "limiter:Input 1"
                        "limiter:Input 2"
                      ];

                      outputs = [
                        "limiter:Output 1"
                        "limiter:Output 2"
                      ];
                    };

                    # Applications connect to this virtual sink.
                    "capture.props" = {
                      "node.name" = "limited_output";
                      "node.description" = "Limited Output";
                      "media.class" = "Audio/Sink";
                      "audio.channels" = 2;
                      "audio.position" = [
                        "FL"
                        "FR"
                      ];
                    };

                    # The processed audio goes to your physical DAC.
                    "playback.props" = {
                      "node.name" = "limited_output_to_pcm5102a";
                      "node.passive" = true;
                      "target.object" = "alsa_output.platform-fe00b840.mailbox.stereo-fallback";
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

          services.pipewire.wireplumber.extraConfig."51-limited-output" = {
            "wireplumber.settings" = {
              "device.routes.default-sink" = "limited_output";
            };
          };

          systemd.user.services.wireplumber.wantedBy = [ "default.target" ];
        }
        (lib.mkIf (audio.mode == i2s-pcm5102a) {
          # Bring in custom device overlays
          nixpkgs.overlays = [
            (final: prev: {
              raspberrypifw = prev.raspberrypifw.overrideAttrs (old: {
                nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ final.dtc ];

                installPhase = (old.installPhase or "") + ''
                  install -d "$out/share/raspberrypi/boot/overlays"

                  ${final.dtc}/bin/dtc \
                    -@ \
                    -I dts \
                    -O dtb \
                    -o "$out/share/raspberrypi/boot/overlays/pcm5102a.dtbo" \
                    ${./audio/pcm5102a.dts}
                '';
              });
            })
          ];

          hardware.raspberry-pi.configtxt.settings.all = {
            dtparam = [ "i2s=on" ];
          };

          hardware.raspberry-pi.configtxt.deviceTreeOverlays.all = lib.mkAfter [
            {
              pcm5102a = { };
            }
          ];
        })
      ]
    );
}
