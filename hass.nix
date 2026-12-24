{ config, lib, pkgs, ... }:

let
  unstable = import <unstable> {};

  source587352 = builtins.fetchTarball
    "https://github.com/NixOS/nixpkgs/archive/6e6f969d403e39ad3d6e133041adc2da7e0f07be.tar.gz";
  pr587352 = import source587352 {};
in
{
  services.home-assistant = {
    enable = true;
    package = unstable.home-assistant;
    configDir = "/var/lib/hass";

    extraComponents = [
      "analytics"
      "androidtv_remote"
      "backup"
      "bluetooth"
      "brother"
      "cast"
      "default_config"
      "ecovacs"
      "esphome"
      "fritz"
      "fritzbox"
      "go2rtc"
      "group"
      "ibeacon"
      "ipp"
      "isal"
      "marketplace"
      "met"
      "min_max"
      "mobile_app"
      "openai_conversation"
      "philips_js"
      "sun"
      "switch_as_x"
      "switchbot"
      "template"
      "upnp"
      "uptime"
      "withings"
      "zha"
    ];

    config = {
      default_config = {};

      frontend.themes = "!include_dir_merge_named themes";
      automation = "!include automations.yaml";
      script = "!include scripts.yaml";
      scene = "!include scenes.yaml";

      http = {
        use_x_forwarded_for = true;
        trusted_proxies = [ "127.0.0.1" ];
        server_host = "127.0.0.1";
        server_port = 8123;
      };
    };
  };

  hardware.bluetooth.enable = true;

  sops.secrets."esphome-dashboard" = {
    sopsFile = ./secrets/esphome.env;
    format = "dotenv";
    restartUnits = [ "esphome.service" ];
  };

  services.esphome = {
    enable = true;
    package = pr587352.esphome-device-builder;
    address = "127.0.0.1";
    remoteBuildAddress = "127.0.0.1";
    openFirewall = false;
    environmentFile = config.sops.secrets."esphome-dashboard".path;
  };

  my.http.hass.port = config.services.home-assistant.config.http.server_port;
  my.http.esphome.port = config.services.esphome.port;

  networking.firewall = {
    allowedTCPPorts = [ 6054 ];
    allowedUDPPorts = [ 1900 5353 ];
  };
}
