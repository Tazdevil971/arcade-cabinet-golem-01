{ ... }:
{
  networking.dhcpcd.enable = true;
  networking.networkmanager.enable = true;

  networking.firewall = {
    enable = true;
    allowPing = true;

    allowedTCPPorts = [ 5000 ];
  };

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
    settings = {
      server = {
        allow-interfaces = [
          "end0"
          "wlan0"
        ];
      };

      publish = {
        disable-publishing = false;
        disable-user-service-publishing = false;
        publish-addresses = true;
        publish-domain = true;
        publish-workstation = true;
      };
    };
  };
}
