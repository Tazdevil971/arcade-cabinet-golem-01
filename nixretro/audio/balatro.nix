{
  config,
  pkgs,
  lib,
  ...
}:
with config.nixretro;
let
  i2s-pcm5102a-balatro = "balatro";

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

  gpio-cmd = "${gpio-python}/bin/python ${gpio-script}";
in
lib.mkIf (audio.output == i2s-pcm5102a-balatro) {
  systemd.services.gpio17-high = {
    description = "Set Raspberry Pi GPIO17 HIGH";

    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-udev-settle.service" ];

    serviceConfig = {
      Type = "simple";
      ExecStart = gpio-cmd;
      Restart = "on-failure";
      RestartSec = "2";
    };
  };
}
