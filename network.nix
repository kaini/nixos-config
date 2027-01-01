{ config, lib, pkgs, ... }:

let
  lan = "enp2s0";
  wan = "enp3s0";
  domain = "lan";
  prefix = "fdcf:0b4f:0a1c:f1c7::";
  router4 = "10.0.0.10";
  router6 = "${prefix}10";
  blocklist = "/var/lib/dns-blocklist/servers.conf";
in
{
  _module.args.routerLan = {
    interface = lan;
    addressService = "network-addresses-${lan}.service";
    ipv4 = router4;
    ipv6 = router6;
  };

  networking = {
    hostName = "rebellion";
    inherit domain;
    search = [ domain ];
    useDHCP = false;
    interfaces.${lan} = {
      ipv4.addresses = [ { address = router4; prefixLength = 24; } ];
      ipv6.addresses = [ { address = router6; prefixLength = 64; } ];
    };
    interfaces.${wan}.useDHCP = true;

    # Never install provider DNS servers, even when the local resolver is down.
    dhcpcd.extraConfig = ''
      interface ${wan}
      nohook resolv.conf
    '';
    nameservers = [ "127.0.0.1" ];
    resolvconf.useLocalResolver = true;

    nftables.enable = true;
    nat = {
      enable = true;
      internalInterfaces = [ lan ];
      externalInterface = wan;
      enableIPv6 = false;
    };

    firewall = {
      enable = true;
      allowPing = true;
      filterForward = true;
      extraInputRules = ''
        iifname "${wan}" meta nfproto ipv4 udp sport 67 udp dport 68 accept
      '';
      interfaces.${lan} = {
        allowedTCPPorts = lib.unique config.my.firewall.openLanTcp;
        allowedUDPPorts = lib.unique config.my.firewall.openLanUdp;
      };
    };
  };

  services.dnsmasq = {
    enable = true;
    resolveLocalQueries = false;
    settings = {
      interface = lan;
      bind-dynamic = true;
      no-hosts = true;
      no-resolv = true;
      server = [ "127.0.0.1#5335" ];
      servers-file = blocklist;
      cache-size = 0; # Unbound caches validated responses.
      stop-dns-rebind = true;
      inherit domain;
      local = [ "/${domain}/" "/use-application-dns.net/" ];

      # The router owns both addresses directly and never requests a lease.
      host-record = [
        "${config.networking.hostName}.${domain},${config.networking.hostName},${router4},${router6}"
        "fritz.box,10.0.0.1,${prefix}1"
      ] ++ lib.mapAttrsToList (name: _: "${name}.pushrax.com,${router4},${router6}") config.my.http;

      dhcp-authoritative = true;
      dhcp-range = [
        "10.0.0.200,10.0.0.254,255.255.255.0,12h"
        "${prefix}200,${prefix}254,slaac,64,12h"
      ];
      dhcp-host = [
        "2C:CF:67:3D:D6:61,voron-trident,10.0.0.11,[${prefix}11]"
        "30:C9:AB:0A:CA:F3,printer,10.0.0.12,[${prefix}12]"
        "04:b4:fe:09:58:e4,fritz,10.0.0.1,[${prefix}1]"
      ];
      dhcp-option = [
        "option:router,${router4}"
        "option:dns-server,${router4}"
        "option:domain-name,${domain}"
        "option:domain-search,${domain}"
        "option6:dns-server,[${router6}]"
        "option6:domain-search,${domain}"
      ];

      # Advertise the on-link prefix without an IPv6 default route.
      enable-ra = true;
      ra-param = "${lan},0,0";
    };
  };

  # Allow dnsmasq to start before the first successful download.
  systemd.tmpfiles.rules = [ "f ${blocklist} 0644 root root -" ];

  systemd.timers.dns-blocklist = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "2min";
      OnUnitActiveSec = "24h";
    };
  };

  systemd.services.dns-blocklist = {
    description = "Update HaGeZi Multi PRO and Threat Intelligence Feeds";
    wants = [ "network-online.target" ];
    after = [ "network-online.target" "dnsmasq.service" "unbound.service" ];
    path = [ pkgs.curl pkgs.gawk pkgs.systemd ];
    serviceConfig = {
      Type = "oneshot";
      StateDirectory = "dns-blocklist";
      WorkingDirectory = "/var/lib/dns-blocklist";
    };
    script = ''
      set -euo pipefail
      export LC_ALL=C
      tmp=$(mktemp -d)
      trap 'rm -rf "$tmp"' EXIT

      # Only server=/domain/ rules can be reloaded via servers-file on SIGHUP.
      for list in pro tif; do
        curl --fail --silent --show-error --compressed --retry 3 --max-time 180 \
          "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/dnsmasq/$list.txt" \
          -o "$tmp/$list"
        awk '
          /^# Number of entries: / { expected = $5 }
          /^#/ { next }
          /^local=\/[a-zA-Z0-9._-]+\/$/ { sub(/^local=/, "server="); print; count++; next }
          { exit 1 }
          END { if (!count || count != expected) exit 1 }
        ' "$tmp/$list" >> "$tmp/servers.conf"
      done

      chmod 0644 "$tmp/servers.conf"
      mv "$tmp/servers.conf" ${blocklist}
      systemctl reload dnsmasq.service
    '';
  };

  services.unbound = {
    enable = true;
    resolveLocalQueries = false;
    # Use packaged DNSSEC keys so bootstrap needs no plaintext DNS queries.
    enableRootTrustAnchor = false;
    settings = {
      server = {
        interface = [ "127.0.0.1" ];
        port = 5335;
        trust-anchor-file = "${pkgs.dns-root-data}/root.key";
        tls-cert-bundle = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
      };
      forward-zone = [{
        name = ''"."'';
        forward-tls-upstream = true;
        forward-first = false;
        forward-addr = [
          "8.8.8.8@853#dns.google"
          "1.1.1.1@853#cloudflare-dns.com"
          "8.8.4.4@853#dns.google"
          "1.0.0.1@853#cloudflare-dns.com"
        ];
      }];
    };
  };

  my.firewall.openLanTcp = [ 53 ];
  my.firewall.openLanUdp = [ 53 67 547 ];
}
