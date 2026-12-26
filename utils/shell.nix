{ pkgs }:
let
  lib = pkgs.lib;
in
pkgs.mkShell {
  nativeBuildInputs = [
    (pkgs.writeShellScriptBin "golem-rebuild-switch" ''
      exec ${lib.getExe pkgs.nixos-rebuild-ng} switch \
        --target-host davide@''${GOLEM_ADDR:-golem-01.local} \
        --flake .#golem-01 \
        --ask-sudo-password
    '')

    (pkgs.writeShellScriptBin "start-video-send" ''
      exec ssh davide@''${GOLEM_ADDR:-golem-01.local} -- \
      ffmpeg -- \
        -f v4l2 \
        -input_format yuyv422 \
        -video_size 480x320 \
        -framerate 25 \
        -i /dev/video0 \
        -an \
        -c:v copy \
        -f rawvideo \
        -flush_packets 1 \
        tcp://0.0.0.0:5000?listen=1
    '')

    (pkgs.writeShellScriptBin "start-video-recv" ''
      exec ffplay \
        -f rawvideo \
        -pixel_format yuyv422 \
        -video_size 480x320 \
        -framerate 25 \
        tcp://''${GOLEM_ADDR:-golem-01.local}:5000
    '')
  ];
}
