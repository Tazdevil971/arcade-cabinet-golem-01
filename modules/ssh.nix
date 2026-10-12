{ ... }:
{
  users.users = {
    davide = {
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIE13OkPQOkTch1pcux7aw9Gp54RaZ8JABGJ02r0pyvbV davide@starship"
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBK4UEb2WETwOoIQJhiCZySv0beLzVfgHT4+jpeNH5BQ davide@kalameet"
      ];
    };
    root = {
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIE13OkPQOkTch1pcux7aw9Gp54RaZ8JABGJ02r0pyvbV davide@starship"
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBK4UEb2WETwOoIQJhiCZySv0beLzVfgHT4+jpeNH5BQ davide@kalameet"
      ];
    };
  };

  services.openssh = {
    enable = true;
    ports = [ 22 ];
    openFirewall = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "yes";
      AllowUsers = [
        "root"
        "davide"
      ];
    };
  };
}
