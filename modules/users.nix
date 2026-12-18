{ pkgs, config, ... }:
{
  users.users.davide = {
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "audio"
      "input"
    ];
    isNormalUser = true;
  };

  environment.systemPackages = with pkgs; [
    nix-index
    nixfmt
    nixfmt-tree
    fatresize
    git
    jq
    samba
    retroarch-free
    config.nixretro.software.internal.emu-snes
    skyscraper
  ];
}
