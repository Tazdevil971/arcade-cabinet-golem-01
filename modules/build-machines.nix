{ ... }:
{
  nix.buildMachines = [
    {
      hostName = "starship.local";
      sshUser = "davide";
      sshKey = "/root/.ssh/starship";
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      protocol = "ssh-ng";
      maxJobs = 3;
      speedFactor = 2;
      supportedFeatures = [
        "kvm"
        "big-parallel"
      ];
      mandatoryFeatures = [ ];
    }
  ];
  nix.distributedBuilds = true;
}
