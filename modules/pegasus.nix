{
  lib,
  pkgs,
  system,
  inputs,
  ...
}:
let
  pkgsKiosk = import inputs.nixpkgs {
    inherit system;
    config = { };
    overlays = [
      (final: prev: {
        qt5 = prev.qt5.overrideScope (
          qtFinal: qtPrev: {
            qtbase = qtPrev.qtbase.overrideAttrs (old: {
              buildInputs = (old.buildInputs or [ ]) ++ [ final.libgbm ];

              configureFlags = (old.configureFlags or [ ]) ++ [
                "-eglfs"
                "-kms"
                "-gbm"
              ];
            });
          }
        );
      })
    ];
  };
  pegasusKiosk = pkgsKiosk.pegasus-frontend.overrideAttrs (old: {
    # Replace cmake with qmake, since the patch breaks cmake
    nativeBuildInputs = (lib.remove pkgsKiosk.cmake old.nativeBuildInputs) ++ [ pkgsKiosk.libsForQt5.qmake ];
    
    patches = (old.patches or [ ]) ++ [
      # The tree already contains a patch to fix the KMS launch
      "${old.src}/etc/rpi4/kms_launch_fix.diff"
    ];
  });
  pegasusKioskWrapper = pkgs.writeShellScriptBin "pegasus-fe-kiosk" (''
    #!/usr/bin/env bash
    QT_QPA_PLATFORM=eglfs \
    QT_QPA_EGLFS_INTEGRATION=eglfs_kms \
    QT_QPA_EGLFS_KMS_ATOMIC=1 \
    ${lib.getExe pegasusKiosk}
  '');
in
{
  environment.systemPackages = [
    pegasusKioskWrapper
  ];
}
