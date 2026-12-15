{ config, lib, pkgs, ... }:

let
  cfg = config.services.part-db;
  environment = pkgs.writeText "partdb.env" (
    lib.concatStringsSep "\n" (lib.mapAttrsToList (name: value: "${name}=\"${toString value}\"") cfg.settings)
    + "\n"
  );
in
{
  sops.secrets."partdb.env" = {
    sopsFile = ./secrets/partdb.env;
    format = "dotenv";
    restartUnits = [ "part-db-setup.service" "part-db-migrate.service" "phpfpm-part-db.service" ];
  };

  services.part-db = {
    enable = true;
    virtualHost = "partdb.pushrax.com";
    settings = {
      DEFAULT_URI = "https://partdb.pushrax.com/";
      TRUSTED_PROXIES = "127.0.0.1";
      TRUSTED_HOSTS = "^(partdb\.pushrax\.com)$";
    };
  };

  services.nginx.virtualHosts.${cfg.virtualHost}.listen = [
    { addr = "127.0.0.1"; port = 8223; }
  ];
  my.http.partdb.port = 8223;

  # Append the sops-managed APP_SECRET without putting it in the Nix store.
  # Older nixpkgs modules make env.local a store symlink; replace that with
  # a private file assembled before database migrations and PHP-FPM start.
  systemd.tmpfiles.settings."part-db" = {
    "/var/lib/part-db/".d = { user = "part-db"; group = "part-db"; mode = "0755"; };
    "/var/lib/part-db/env.local" = lib.mkForce { };
    "/var/lib/part-db/public/media/".d = { user = "part-db"; group = "part-db"; mode = "0755"; };
    "/var/lib/part-db/uploads/".d = { user = "part-db"; group = "part-db"; mode = "0750"; };
    "/var/lib/part-db/share/".d = { user = "part-db"; group = "part-db"; mode = "0750"; };
  };

  systemd.services.part-db-setup = {
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-tmpfiles-setup.service" ];
    requires = [ "systemd-tmpfiles-setup.service" ];
    before = [ "part-db-migrate.service" ];
    restartTriggers = [ environment ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      UMask = "0077";
    };
    script = lib.mkForce ''
      install -m 0600 -o part-db -g part-db ${environment} /var/lib/part-db/env.local.new
      cat ${config.sops.secrets."partdb.env".path} >> /var/lib/part-db/env.local.new
      mv -Tf /var/lib/part-db/env.local.new /var/lib/part-db/env.local
    '';
  };
  systemd.services.part-db-migrate = {
    after = [ "part-db-setup.service" ];
    requires = [ "part-db-setup.service" ];
  };
}
