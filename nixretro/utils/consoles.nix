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
}
