# This is my NixOS config

This readme file contains some notes for me.

The current NixOS channels are:

```
$ sudo nix-channel --list
nixos https://channels.nixos.org/nixos-26.11
unstable https://channels.nixos.org/nixos-unstable
```

## Security model

* The server is only reachable from inside my private VPN and my local LAN.
* Physical tampering is not in scope.

## Add or edit a secret

```sh
nix-shell -p sops --run "sops secrets/example.yaml"
```

## Access Borg

`~/.ssh/config`
```plain
Host storagebox
    HostName XXXXXXXX.your-storagebox.de
    Port 23
    User XXXXXXXX
    IdentitiesOnly yes
    BatchMode yes
    StrictHostKeyChecking yes
```

```sh
nix-shell -p borgbackup
borg list ssh://storagebox/./nixos-borg
```

## Development machine setup

Install nix (the package manager).

```sh
mkdir -p ~/.config/sops/age
nix-shell -p ssh-to-age --run "ssh-to-age -private-key -i ~/.ssh/id_ed25519 > ~/.config/sops/age/keys.txt"
```
