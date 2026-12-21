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
      dns.upstreams = [ "10.0.0.1" ];
      dns.interface = "enp2s0";
      dns.listeningMode = "LOCAL";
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
