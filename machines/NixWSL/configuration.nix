# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

# NixOS-WSL specific options are documented on the NixOS-WSL repository:
# https://github.com/nix-community/NixOS-WSL

{ config, lib, pkgs, ... }:

let
  sshKeys = import ../../resources/ssh-keys/koyama.nix;
in
{
  imports = [
    ../../common/nixos/docker.nix
    ../../common/nixos/fonts.nix
    ../../common/nixos/nix.nix
    ../../common/nixos/programs.nix
    ../../common/nixos/nixos-vscode-server.nix
    ../../common/nixos/ssh.nix
    ../../common/nixos/tailscale.nix
  ];

  wsl.enable = true;
  wsl.defaultUser = "nixos";
  networking.resolvconf.enable = false;
  users.users.nixos = {
    isNormalUser = true;
    extraGroups = ["wheel" "docker"];
    openssh.authorizedKeys.keys = sshKeys;
    # SSH や herdr のセッションを切っても systemd user サービスを止めない。
    linger = true;
  };
  nix = {
    settings = {
      experimental-features = ["nix-command" "flakes"];
    };
  };

  # WSL の underlay は path MTU 1280 だが eth0 が 1360 のままだと、
  # 大きい TLS パケットが落ちて cache.nixos.org などへ接続できなくなる。
  systemd.services.wsl-mtu = {
    description = "Clamp eth0 MTU to the WSL underlay path MTU";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-udevd.service" ];
    before = [ "nix-daemon.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = "${pkgs.iproute2}/bin/ip link set dev eth0 mtu 1280";
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It's perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.11"; # Did you read the comment?
}
