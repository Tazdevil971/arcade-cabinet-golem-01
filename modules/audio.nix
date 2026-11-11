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
    enable-hdmi-audio = mkOption {
      type = types.bool;
      default = false;
    };
    enable-analog-audio = mkOption {
      type = types.bool;
      default = false;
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

          services.pipewire = {
            enable = true;
            alsa.enable = true;
            alsa.support32Bit = true;
          };

          # Force HDMI audio
          hardware.raspberry-pi.configtxt.deviceTreeOverlays.all = [
            {
              vc4-kms-v3d = {
                noaudio = !audio.enable-hdmi-audio;
              };
            }
          ];

          # Force onboard analog audio
          hardware.raspberry-pi.configtxt.settings.all = {
            dtparam = [
              (if audio.enable-analog-audio then "audio=on" else "audio=off")
            ];
          };
        }
        (lib.mkIf (audio.mode == "I2S-PCM5102A") {
          nixretro.audio.enable-hdmi-audio = lib.mkDefault false;
          nixretro.audio.enable-analog-audio = lib.mkDefault false;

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
