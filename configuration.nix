# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{
  config,
  lib,
  pkgs,
  ...
}:

let
  pegasusQt = pkgs.libsForQt5.overrideScope (
    qtFinal: qtPrev: {
      qtbase = qtPrev.qtbase.overrideAttrs (old: {
        buildInputs = (old.buildInputs or [ ]) ++ [
          pkgs.libgbm
        ];

        configureFlags = (old.configureFlags or [ ]) ++ [
          "-eglfs"
          "-kms"
          "-gbm"
        ];
      });
    }
  );

  pegasusPegasusQt = pkgs.pegasus-frontend.override {
    libsForQt5 = pegasusQt;
  };
in
{
  imports = [ ./hardware-configuration.nix ];

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  qt.enable = true;
  networking.hostName = "golem-01";
  time.timeZone = "Europe/Rome";

  users.users.davide = {
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
    ];
    isNormalUser = true;
  };

  environment.systemPackages = with pkgs; [
    nix-index
    nixfmt
    nixfmt-tree
    fatresize
    git
    pegasusPegasusQt
    jq
  ];

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "25.11"; # Did you read the comment?
}
