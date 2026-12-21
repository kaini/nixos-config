{ config, lib, pkgs, ... }:

let
  check-login-sh = pkgs.writeShellApplication {
    name = "check-obsidian-headless-login";
    runtimeInputs = [ pkgs.obsidian-headless pkgs.coreutils pkgs.which ];
    text = ''
      LOGIN="$(ob login < /dev/null || true)"
      if [[ "$LOGIN" != "Logged in as"* ]]; then
        echo "Not logged in to Obsidian. Please run"
        echo "  sudo -u $(whoami) $(which ob) login"
        echo "to authenticate."
        exit 1
      fi
    '';
  };

  vault-dir = "/var/lib/obsidian-vault";
  vault-config = "/var/lib/obsidian-config";
in
{
  systemd.tmpfiles.rules = [
    "d ${vault-dir} 0770 10000 10000 -"
    "d ${vault-config} 0770 10000 10000 -"
  ];

  users.groups.obsidian = {
    gid = 10000;
  };

  users.users.obsidian = {
    isSystemUser = true;
    uid = 10000;
    group = "obsidian";
    home = vault-config;
  };

  systemd.services.obsidian-headless = {
    description = "obsidian-headless sync";
    after = [ "network.target" ];
    wants = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      User = "obsidian";
      Group = "obsidian";
      Type = "simple";
      ExecStartPre = "${check-login-sh}/bin/check-obsidian-headless-login";
      ExecStart = "${pkgs.obsidian-headless}/bin/ob sync --path ${vault-dir} --continuous";
      Restart = "always";
      RestartSec = 5;

      NoNewPrivileges = true;
      PrivateTmp = true;
      PrivateDevices = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectControlGroups = true;
      RestrictSUIDSGID = true;
      UMask = "0077";
      ReadWritePaths = [
        vault-dir
        vault-config
      ];
    };
  };
}
