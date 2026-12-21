# This is my NixOS config

This readme file contains some notes for me.

## Security model

* The server is only reachable from inside my private VPN and my local LAN.
* Physical tampering is not in scope.

## Add or edit a secret

```sh
nix-shell -p sops --run "sops secrets/example.yaml"
```

## Test a derivation

```sh
nix-build --expr '(import <nixpkgs> {}).callPackage ./default.nix {}'
```

## Development machine setup

Install nix (the package manager).

```sh
mkdir -p ~/.config/sops/age
nix-shell -p ssh-to-age --run "ssh-to-age -private-key -i ~/.ssh/id_ed25519 > ~/.config/sops/age/keys.txt"
```
