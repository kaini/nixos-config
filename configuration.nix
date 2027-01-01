{ lib, ... }:

let
  lanPorts = protocol: lib.mkOption {
    type = lib.types.listOf lib.types.port;
    default = [];
    description = "${protocol} ports to open on the LAN interface only.";
  };
in
{
  imports = [
    "${builtins.fetchTarball {
      url = "https://github.com/Mic92/sops-nix/archive/031cadb3ecf121a36c6808fd920bc7475e4215e7.tar.gz";
      sha256 = "sha256-aE8NIdGrZ/b9c6htSyYU7kl9tEXyLayCduCYMewX1Yw=";
    }}/modules/sops"

    ./backup.nix
    ./base.nix
    ./haproxy.nix
    ./hardware-configuration.nix
    ./hass.nix
    ./network.nix
    ./obsidian.nix
    ./partdb.nix
    ./syncthing.nix
    ./vaultwarden.nix
  ];

  options.my = {
    http = lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule {
        options.port = lib.mkOption {
          type = lib.types.port;
        };
      });
      default = {};
    };

    firewall = {
      openLanTcp = lanPorts "TCP";
      openLanUdp = lanPorts "UDP";
    };
  };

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
  config.system.stateVersion = "26.05"; # Did you read the comment?
}
