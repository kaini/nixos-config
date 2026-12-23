{ config, lib, pkgs, ... }:

{
  sops.secrets."pihole.env" = {
    sopsFile = ./secrets/pihole.env;
    format = "dotenv";
    restartUnits = [ "pihole-ftl.service" ];
  };

  services.pihole-ftl = {
    enable = true;
    openFirewallDNS = true;
    settings = {
      dns.upstreams = [ "1.1.1.1" "8.8.8.8" "1.0.0.1" "8.8.4.4" ];
      dns.interface = "enp2s0";
      dns.listeningMode = "LOCAL";
      dns.domain.name = "fritz.box";
      dns.hosts = [
        "10.0.0.10 rebellion.fritz.box"
        "10.0.0.11 voron-trident.fritz.box"
        "10.0.0.12 printer.fritz.box"
        "10.0.0.1 fritz.box"
      ];
      ntp.ipv4.active = false;
      ntp.ipv6.active = false;
      ntp.sync.active = false;
    };
    lists = [
      {
        url = "https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/adblock/pro.txt";
        type = "block";
        enabled = true;
        description = "hagezi blocklist";
      }
    ];
  };

  services.pihole-web = {
    enable = true;
    ports = [ "127.0.0.1:8001" ];
    hostName = "pihole.pushrax.com";
  };

  systemd.services.pihole-ftl.serviceConfig.EnvironmentFile = lib.mkAfter [
    config.sops.secrets."pihole.env".path
  ];

  my.http.pihole.port = 8001;
}
