{ pkgs }:
{
  skyscraper-watcher = pkgs.callPackage ./skyscraper-watcher.nix { };
}
// (pkgs.callPackage ./pegasus.nix { })
// (pkgs.callPackage ./retroarch.nix { })
