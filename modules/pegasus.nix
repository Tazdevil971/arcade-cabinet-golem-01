{
  pkgs,
  ...
}:
{
  environment.systemPackages = [
    pkgs.pegasus-golem
  ];
}
