{ config, lib, pkgs, ... }:

{
  imports = [
    "${builtins.fetchTarball {
      url = "https://github.com/Mic92/sops-nix/archive/c60841d57ffe90c58b845298e873b63cca15afdd.tar.gz";
      sha256 = "sha256:01zjxg2bf3j1k58hhzs722zhid61hgr0acy500d8q7apxc5y9yhn";
    }}/modules/sops"

    ./backup.nix
    ./base.nix
    ./haproxy.nix
    ./hardware-configuration.nix
    ./hass.nix
    ./obsidian.nix
    ./partdb.nix
    ./pihole.nix
    ./syncthing.nix
    ./vaultwarden.nix
  ];

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.05"; # Did you read the comment?
}
