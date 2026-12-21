{ config, lib, ... }:

let
  host = "partdb.pushrax.com";
  port = 8223;
in
{
  sops.secrets."partdb.env" = {
    sopsFile = ./secrets/partdb.env;
    format = "dotenv";
    restartUnits = [ "part-db-setup.service" "part-db-migrate.service" "phpfpm-part-db.service" ];
  };

  services.part-db = {
    enable = true;
    virtualHost = host;
    environmentFile = config.sops.secrets."partdb.env".path;
    settings = {
      DEFAULT_URI = "https://${host}/";
      TRUSTED_PROXIES = "127.0.0.1";
      TRUSTED_HOSTS = "^${lib.escapeRegex host}$";
    };
  };

  services.nginx.virtualHosts.${host}.listen = [
    { addr = "127.0.0.1"; inherit port; }
  ];
  my.http.partdb.port = port;
}
