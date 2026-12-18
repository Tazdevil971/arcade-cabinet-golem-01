{ config, lib, ... }:
with config.nixretro;
let
  i2s-pcm5102a = "I2S-PCM5102A";
  i2s-pcm5102a-balatro = "balatro";
in
lib.mkIf (audio.output == i2s-pcm5102a || audio.output == i2s-pcm5102a-balatro) {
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
            ${./pcm5102a.dts}
        '';
      });
    })
  ];

  hardware.raspberry-pi.configtxt.deviceTreeOverlays.all = lib.mkAfter [
    {
      pcm5102a = { };
    }
  ];
}
