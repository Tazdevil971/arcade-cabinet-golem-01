{ ... }:
{
  home.username = "root";
  home.homeDirectory = "/root";

  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Davide Mor";
        email = "tazdevil971@gmail.com";
      };
    };
  };

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      "Host starship.local" = {
        IdentitiesOnly = true;
        Port = 22;
        User = "davide";
        IdentityFile = "/root/.ssh/starship";
      };
      "Host git.tazdevil971.dedyn.io" = {
        IdentitiesOnly = true;
        Port = 22;
        User = "forgejo";
        IdentityFile = "/root/.ssh/forgejo";
      };
    };
  };

  programs.home-manager.enable = true;

  # This value determines the Home Manager release that your
  # configuration is compatible with. This helps avoid breakage
  # when a new Home Manager release introduces backwards
  # incompatible changes.
  #
  # You can update Home Manager without changing this value. See
  # the Home Manager release notes for a list of state version
  # changes in each release.
  home.stateVersion = "25.11";
}
