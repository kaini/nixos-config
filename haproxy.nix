{ config, lib, routerLan, ... }:

let
  cfg = config.my.http;
  addresses = [ "127.0.0.1" "[::1]" routerLan.ipv4 "[${routerLan.ipv6}]" ];
  listeners = port: lib.concatMapStringsSep "," (addr: "${addr}:${toString port}") addresses;
in {
  options.my.http = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule ({ port, ... }: {
      options = {
        port = lib.mkOption {
          type = lib.types.port;
        };
      };
    }));
    default = {};
  };

  config = {
    sops.secrets."acme.env" = {
      sopsFile = ./secrets/acme.env;
      format = "dotenv";
    };

    security.acme = {
      acceptTerms = true;
      defaults.email = "stuff@pushrax.com";

      certs."homelab.pushrax.com" = {
        domain = "*.pushrax.com";
        dnsProvider = "gandiv5";
        environmentFile = config.sops.secrets."acme.env".path;
        reloadServices = [ "haproxy" ];
        group = "haproxy";
      };
    };

    services.haproxy = {
      enable = true;
      config = ''
        global
            log /dev/log local0
            log /dev/log local1 notice

            h2-workaround-bogus-websocket-clients

        defaults
            mode http
            log global

            timeout connect 5s
            timeout client 30s
            timeout server 30s
            timeout tunnel 1h

        frontend http
            bind ${listeners 80}
            http-request redirect scheme https code 301

        frontend https
            bind ${listeners 443} ssl crt /var/lib/acme/homelab.pushrax.com/full.pem alpn h2,http/1.1
            bind quic4@127.0.0.1:443,quic4@${routerLan.ipv4}:443 ssl crt /var/lib/acme/homelab.pushrax.com/full.pem alpn h3
            bind quic6@[::1]:443,quic6@[${routerLan.ipv6}]:443 ssl crt /var/lib/acme/homelab.pushrax.com/full.pem alpn h3

            http-response set-header Strict-Transport-Security "max-age=63072000; includeSubDomains; preload"
            http-request del-header Forwarded
            http-request set-header X-Real-IP %[src]
            http-request set-header X-Forwarded-For %[src]
            http-request set-header X-Forwarded-Proto https
            http-request set-header X-Forwarded-Port 443
            http-request del-header X-Forwarded-Host

            ${lib.concatMapAttrsStringSep "\n    " (name: value: "use_backend ${name} if { req.hdr(host) -i ${name}.pushrax.com }") cfg}
        
        ${
          lib.concatMapAttrsStringSep
            "\n"
            (name: value: ''
              backend ${name}
                  server ${name}1 127.0.0.1:${toString value.port} check
            '')
            cfg
        }
      '';
    };

    systemd.services.haproxy = {
      wants = [ routerLan.addressService ];
      after = [ routerLan.addressService ];
      reloadTriggers = [ config.environment.etc."haproxy.cfg".source ];
    };

    my.firewall.openLanTcp = [ 80 443 ];
    my.firewall.openLanUdp = [ 443 ];
  };
}
