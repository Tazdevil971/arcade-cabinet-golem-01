{
  lib,
  pkgs,
  stdenv,
  ...
}:
let
  qt5-kms = pkgs.qt5.overrideScope (
    qtFinal: qtPrev: {
      qtbase = qtPrev.qtbase.overrideAttrs (old: {
        buildInputs = (old.buildInputs or [ ]) ++ [ pkgs.libgbm ];

        configureFlags = (old.configureFlags or [ ]) ++ [
          "-eglfs"
          "-kms"
          "-gbm"
        ];
      });
    }
  );
  src = pkgs.fetchFromGitHub {
    owner = "mmatyas";
    repo = "pegasus-frontend";
    rev = "3702598cf973c9573645b0ea732abad004427dc3";
    fetchSubmodules = true;
    hash = "sha256-3hxnNSu8a6H/yPWjNh7b2RUyTZmf+qCaDkLWoxlatgM=";
  };
in
rec {
  pegasus-frontend = stdenv.mkDerivation {
    pname = "pegasus-frontend";
    version = "0-unstable-3702598cf973c9573645b0ea732abad004427dc3";

    inherit src;

    patches = [
      # The tree already contains a patch to fix the KMS launch
      "${src}/etc/rpi4/kms_launch_fix.diff"
    ];

    nativeBuildInputs = [
      qt5-kms.qmake
      qt5-kms.qttools
      qt5-kms.wrapQtAppsHook
      pkgs.pkg-config
    ];

    buildInputs = [
      qt5-kms.qtbase
      qt5-kms.qtgraphicaleffects
      qt5-kms.qtimageformats
      qt5-kms.qtmultimedia
      qt5-kms.qtsvg
      qt5-kms.qtx11extras
      pkgs.sqlite
      pkgs.SDL2
    ];

    qmakeFlags = [
      "QMAKE_LIBS_LIBDL=-ldl"
      "INSTALL_BINDIR=${placeholder "out"}/bin"
      "INSTALL_ICONDIR=${placeholder "out"}/share/pixmaps"
      "INSTALL_DESKTOPDIR=${placeholder "out"}/share/applications"
      "USE_SDL_GAMEPAD=1"
    ];

    meta = {
      description = "Cross platform, customizable graphical frontend for launching emulators and managing your game collection";
      mainProgram = "pegasus-fe";
      homepage = "https://pegasus-frontend.org/";
      license = lib.licenses.gpl3Plus;
      platforms = lib.platforms.linux;
    };
  };

  pegasus-frontend-kms = pkgs.writeShellScriptBin "pegasus-fe-kms" ''
    #!/usr/bin/env bash
    QT_QPA_PLATFORM=eglfs \
    QT_QPA_EGLFS_INTEGRATION=eglfs_kms \
    QT_QPA_EGLFS_KMS_ATOMIC=1 \
    exec ${lib.getExe pegasus-frontend} "$@"
  '';
}
