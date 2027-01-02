{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.nixretro;
  consts = import ../common/constants.nix;
in
lib.mkMerge [
  (lib.mkIf
    (
      cfg.audio.output == consts.rpi-i2s-pcm5102a-generic
      || cfg.audio.output == consts.rpi-i2s-pcm5102a-balatro
    )
    {
      # Bring in custom device overlays
      # Configure the overlay both as a standard overlay, and a rpi fw patch
      hardware.deviceTree.overlays = [
        {
          name = "pcm5102a-overlay";
          dtsFile = ./rpi-i2s-pcm5102a/pcm5102a.dts;
        }
      ];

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
                ${./rpi-i2s-pcm5102a/pcm5102a.dts}
            '';
          });
        })
      ];

      hardware.raspberry-pi.configtxt.deviceTreeOverlays.all = lib.mkAfter [
        {
          pcm5102a = { };
        }
      ];

      hardware.raspberry-pi.configtxt.settings.all.dtparam = [
        "i2s=on"
      ];

      nixretro.audio.internal.output-sink-name = "alsa_output.platform-sound.stereo-fallback";
    }
  )
  (lib.mkIf (cfg.audio.output == consts.rpi-i2s-pcm5102a-balatro) {
    systemd.services.gpio17-high = {
      description = "Set Raspberry Pi GPIO17 HIGH";

      wantedBy = [ "multi-user.target" ];
      after = [ "systemd-udev-settle.service" ];

      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${lib.getExe' pkgs.raspi-utils "pinctrl"} set 17 op dh";
      };
    };
  })
]
