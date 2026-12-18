{ ... }:
{
  networking.dhcpcd.enable = true;
  networking.networkmanager.enable = true;
  
  networking.firewall = {
    enable = true;
    allowPing = true;

    extraCommands = ''
      # Block IPs from Meta, the jews control the world
      iptables -A INPUT -s 57.141.0.0/16 -j DROP
      iptables -A INPUT -s 57.142.0.0/15 -j DROP
      iptables -A INPUT -s 57.144.0.0/14 -j DROP
      iptables -A INPUT -s 57.148.0.0/15 -j DROP
    '';
  };

  services.avahi = {
    enable = true;
    allowInterfaces = [
      "end0"
      "wlan0"
    ];
    nssmdns4 = true;
    openFirewall = true;
    publish = {
      enable = true;
      addresses = true;
      domain = true;
      userServices = true;
      workstation = true;
    };
  };
}
