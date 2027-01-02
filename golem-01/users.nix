{ pkgs, config, ... }:
{
  users.users.davide = {
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "audio"
      "input"
      "gameshare"
    ];
    isNormalUser = true;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAII7ukTe+bLt8aP/VMTT2ia9/szOtYTRKSsiSqyi67FgK"
    ];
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
    skyscraper
    ffmpeg
    nixretro.pegasus-frontend-kms
  ];
}
