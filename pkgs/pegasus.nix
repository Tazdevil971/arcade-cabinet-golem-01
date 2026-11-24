{
  lib,
  pkgs,
  system,
  inputs,
  ...
}:
let
  pkgs-kms = import inputs.nixpkgs {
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
  pegasus-golem = pkgs-kms.pegasus-frontend.overrideAttrs (old: {
    # Replace cmake with qmake, since the patch breaks cmake
    nativeBuildInputs = (lib.remove pkgs-kms.cmake old.nativeBuildInputs) ++ [ pkgs-kms.libsForQt5.qmake ];
    
    patches = (old.patches or [ ]) ++ [
      # The tree already contains a patch to fix the KMS launch
      "${old.src}/etc/rpi4/kms_launch_fix.diff"
    ];
  });
  pegasus-golem-launcher = pkgs.writeShellScriptBin "pegasus-golem" ''
    #!/usr/bin/env bash
    QT_QPA_PLATFORM=eglfs \
    QT_QPA_EGLFS_INTEGRATION=eglfs_kms \
    QT_QPA_EGLFS_KMS_ATOMIC=1 \
    ${lib.getExe pegasus-golem}
  '';
in
  pegasus-golem-launcher
