{ lib }:
rec {
  list = [
    # Second generation
    "atari2600"
    "intellivision"

    # Nintendo
    "nes"
    "snes"

    # Nintendo (handheld)
    "gb"
    "gbc"
    "gba"

    # Sega
    "mastersystem"
    "megadrive"
    "segacd"
    "sega32x"
    "saturn"

    # Sony
    "psx"
  ];

  forEach = f: (lib.map f list);

  sources = {
    all = [
      "screenscraper"
      "thegamesdb"
      "igdb"
      "mobygames"
      "openretro"
    ];
  };

  sourcesFor = console: (sources.${console} or [ ]) ++ sources.all;

  forEachSource = f: (lib.unique (lib.flatten (lib.attrValues sources)));
}
