{
  pkgs,
  lib,
  stdenv,
  ...
}:
{
  retroarch-bare =
    let
      commitHash = "aa0a99ef61b52032f77675a48362927a64cf0037";
    in
    stdenv.mkDerivation {
      # Unstable RetroArch compiled with SDL3 support

      pname = "retroarch-bare";
      version = "1.22.2-unstable-${commitHash}";

      src = pkgs.fetchFromGitHub {
        owner = "libretro";
        repo = "RetroArch";
        hash = "sha256-xvH/0Nqq/lMq9eY8vsXqUV5j3gI1eyM7bmS/2isso+M=";
        rev = commitHash;
      };

      nativeBuildInputs = with pkgs; [
        pkg-config
        qt6.wrapQtAppsHook
        wrapGAppsHook3
        makeBinaryWrapper
      ];

      buildInputs = with pkgs; [
        ffmpeg_7
        flac
        freetype
        libGL
        libGLU
        libxml2
        mbedtls
        python3
        qt6.qtbase
        sdl3
        spirv-tools
        zlib
        vulkan-loader
        alsa-lib
        dbus
        libdrm
        libpulseaudio
        libv4l
        libgbm
        pipewire
        udev
      ];

      enableParallelBuilding = true;

      configureFlags = [
        "--disable-update_cores"
        "--enable-mbedtls"
        "--enable-zlib"
        "--enable-sdl3"
        # https://github.com/libretro/RetroArch/issues/18370
        # "--disable-builtinflac"
        "--disable-update_assets"
        "--disable-update_core_info"
        "--enable-dbus"
        "--enable-egl"
        "--enable-kms"
      ];

      postInstall =
        let
          libraryPath = lib.makeLibraryPath [ pkgs.vulkan-loader ];
        in
        ''
          wrapProgram $out/bin/retroarch \
            --prefix LD_LIBRARY_PATH ':' ${libraryPath}

          mkdir -p $out/share/icons/hicolor/scalable
          mv $out/share/{pixmaps,icons/hicolor/scalable/apps}
        '';

      preFixup = ''
        rm $out/bin/retroarch-cg2glsl
        rm $out/share/man/man6/retroarch-cg2glsl.6*
      '';

      meta = {
        homepage = "https://libretro.com";
        description = "Multi-platform emulator frontend for libretro cores";
        license = lib.licenses.gpl3Plus;
        platforms = lib.platforms.linux;
        mainProgram = "retroarch";
      };
    };

  retroarch-joypad-autoconfig =
    let
      commitHash = "054056810fc306ab307498511d0c2971cadd7420";
    in
    pkgs.retroarch-joypad-autoconfig.overrideAttrs {
      version = "1.22.0-unstable-${commitHash}";
      src = pkgs.fetchFromGitHub {
        owner = "libretro";
        repo = "retroarch-joypad-autoconfig";
        hash = "sha256-V+aPhrpY1j3CbDVKAtmeLfKftrIxXwWaiwYFoAQFY5M=";
        rev = commitHash;
      };
    };
}
