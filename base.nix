{ config, lib, pkgs, ... }:

{
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;

  fileSystems."/".options = [ "noatime" ];
  fileSystems."/home".options = [ "noatime" ];
  fileSystems."/var".options = [ "noatime" ];
  fileSystems."/srv".options = [ "noatime" ];
  fileSystems."/nix".options = [ "noatime" ];
  fileSystems."/boot".options = [ "noatime" ];
  fileSystems."/mnt/btr_pool" = {
    device = "/dev/disk/by-uuid/b8335a66-f76b-47a3-908a-a132f3df68bb";
    fsType = "btrfs";
    options = [ "subvolid=5" "noatime" ];
  };
  
  networking = {
    hostName = "rebellion";
    useDHCP = false;
    interfaces.enp2s0.useDHCP = true;
    dhcpcd.extraConfig = ''
      nohook resolv.conf
    '';
    resolvconf.extraConfig = ''
      resolv_conf_local_only=NO
    '';
    nameservers = [ "127.0.0.1" "8.8.8.8" ];
  };

  # Select internationalisation properties.
  time.timeZone = "Europe/Vienna";
  i18n.defaultLocale = "en_US.UTF-8";
  console = {
    font = "Lat2-Terminus16";
    keyMap = "en";
  };

  users.users.michael = {
    isNormalUser = true;
    extraGroups = ["wheel"];

    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFRlrKF8fWgH82yPLq8+/yEyf6SJ+/OyFhVL7mD83MuN stuff@nero"
    ];
  };

  security.sudo = {
    enable = true;
    wheelNeedsPassword = false;
  };

  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = [
    pkgs.net-tools
    pkgs.dnslookup
    pkgs.openssl
    pkgs.usbutils
    pkgs.file
    pkgs.tree
    pkgs.wget
    pkgs.lsof
    pkgs.jq
  ];
  programs.vim.enable = true;
  programs.vim.defaultEditor = true;
  programs.htop.enable = true;
  programs.git.enable = true;

  system.autoUpgrade.enable = true;
  system.autoUpgrade.allowReboot = true;

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      PermitRootLogin = "no";
      KbdInteractiveAuthentication = false;
      AuthenticationMethods = "publickey";
      AllowUsers = [ "michael" ];
      X11Forwarding = false;
    };
  };

  sops.age = {
    sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
    keyFile = "/var/lib/sops-nix/key.txt";
    generateKey = true;
  };
}
