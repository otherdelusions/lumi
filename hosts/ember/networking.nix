{
  inputs,
  lib,
  self,
  ...
}:
{
  imports = [
    inputs.stealthsurf.nixosModules.default
    self.nixosModules.zapret
    ./tls.nix
  ];

  networking = {
    enableIPv6 = false;
    firewall.allowedUDPPorts = [ 5353 ]; # mdns
    networkmanager = {
      enable = true;

      # prevent NetworkManager from using DNS servers advertised via DHCP
      dns = lib.mkForce "none";
      settings.main.systemd-resolved = false;
    };
  };

  systemd.services.NetworkManager-wait-online.enable = false;

  boot.kernel.sysctl."net.ipv4.tcp_fastopen" = 0; # else DoT won't work

  services = {
    resolved = {
      enable = true;
      settings.Resolve = {
        DNS = [
          "1.1.1.1#one.one.one.one"
          "1.0.0.1#one.one.one.one"
        ];
        MulticastDNS = "resolve"; # mdns
        DNSOverTLS = "yes"; # no fallback to plain
        Domains = [ "~." ];
        FallbackDNS = "";
      };
    };
  };

  netsec.zapret = {
    enable = true;
    strategy = "strat_2";
  };

  programs.stealthsurf.enable = true;
}
