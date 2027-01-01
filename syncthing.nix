{ config, routerLan, ... }:

{
  sops.secrets."syncthing-gui-password" = {
    sopsFile = ./secrets/syncthing.yaml;
    format = "yaml";
    key = "SYNCTHING_GUI_PASSWORD";
  };

  sops.templates."syncthing-gui-password" = {
    content = config.sops.placeholder."syncthing-gui-password";
    owner = "syncthing";
    restartUnits = [ "syncthing-init.service" ];
  };

  systemd.services.syncthing = {
    wants = [ routerLan.addressService ];
    after = [ routerLan.addressService ];
  };

  services.syncthing = {
    enable = true;
    openDefaultPorts = false;
    overrideDevices = false;
    overrideFolders = false;

    settings.options = {
      listenAddresses = [
        "tcp4://${routerLan.ipv4}:22000"
        "tcp6://[${routerLan.ipv6}]:22000"
        "quic4://${routerLan.ipv4}:22000"
        "quic6://[${routerLan.ipv6}]:22000"
      ];
      natEnabled = false;
      relaysEnabled = false;
    };

    # The GUI is only reachable through the local reverse proxy.
    guiAddress = "127.0.0.1:8384";
    guiPasswordFile = config.sops.templates."syncthing-gui-password".path;
    settings.gui = {
      user = "syncthing";
      # HAProxy preserves the public Host header, which Syncthing would
      # otherwise reject because its GUI listens on localhost.
      insecureSkipHostcheck = true;
    };
  };

  my.http.syncthing.port = 8384;
  my.firewall.openLanTcp = [ 22000 ];
  my.firewall.openLanUdp = [ 21027 22000 ];
}
