{ config, lib, pkgs, ... }:

let
  pool = "/mnt/btr_pool";
  snapshots = "${pool}/borg-snapshots";
  subvolumes = [ "root" "home" "var" "srv" ];
  volumes = lib.escapeShellArgs subvolumes;
  username = config.sops.placeholder."borg/username";

  cleanup = ''
    failed=0
    for volume in ${volumes}; do
      path="${snapshots}/$volume"
      if [[ -d "$path" ]]; then
        btrfs subvolume delete "$path" || failed=1
      fi
    done
    exit "$failed"
  '';
in
{
  sops.secrets = lib.genAttrs [ "borg/username" "borg/private_key" "borg/passphrase" ] (name: {
    sopsFile = ./secrets/borg.yaml;
    key = lib.removePrefix "borg/" name;
  });

  sops.templates."borg-ssh-config".content = ''
    Host storagebox
      HostName ${username}.your-storagebox.de
      Port 23
      User ${username}
      IdentityFile ${config.sops.secrets."borg/private_key".path}
      IdentitiesOnly yes
      BatchMode yes
      StrictHostKeyChecking yes
  '';

  systemd.tmpfiles.rules = [ "d ${snapshots} 0700 root root -" ];

  services.borgbackup.jobs.hetzner = {
    repo = "ssh://storagebox/./";
    doInit = false;
    encryption = {
      mode = "repokey";
      passCommand = "cat ${config.sops.secrets."borg/passphrase".path}";
    };
    environment = {
      BORG_RSH = "ssh -F ${config.sops.templates."borg-ssh-config".path}";
      BORG_REMOTE_PATH = "borg-1.4";
    };

    startAt = "*-*-* 03:30:00";
    persistentTimer = true;
    archiveBaseName = config.networking.hostName;
    appendFailedSuffix = false;
    extraCreateArgs = "--stats";
    paths = subvolumes;
    readWritePaths = [ snapshots ];
    preHook = ''
      cd ${snapshots}
      for volume in ${volumes}; do
        btrfs subvolume snapshot -r "${pool}/$volume" "$volume"
      done
    '';

    # The server must enforce --append-only for this key so compact is a no-op.
    prune = {
      prefix = "${config.networking.hostName}-";
      keep = {
        daily = 7;
        weekly = 5;
        monthly = 12;
      };
    };
  };

  systemd.services.borgbackup-job-hetzner = {
    path = [ pkgs.btrfs-progs ];
    unitConfig.RequiresMountsFor = [ pool ];
    serviceConfig.UMask = "0077";
    # Recover stale snapshots after power loss and clean up even on failure.
    preStart = cleanup;
    postStop = cleanup;
  };
}
