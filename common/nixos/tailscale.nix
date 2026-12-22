{ config, lib, pkgs, ... }:
let
  tailscaleUser =
    if (config.wsl.enable or false) then
      config.wsl.defaultUser
    else
      "koyama";
  tailscaleHome = config.users.users.${tailscaleUser}.home or "/home/${tailscaleUser}";
in
{
  services.tailscale = {
    enable = true;
    useRoutingFeatures = "client";
    extraSetFlags = [
      "--accept-routes=true"
      "--exit-node-allow-lan-access=true"
      "--operator=${tailscaleUser}"
    ];
  };
  networking.firewall = {
    enable = true;
    trustedInterfaces = [ "tailscale0" ];
    allowedUDPPorts = [ config.services.tailscale.port ];
  };

  # Clamp TCP MSS for forwarded traffic egressing via tailscale0 (MTU 1280) so
  # Incus VMs/containers with MTU 1500 do not stall on large responses.
  networking.nftables.tables.tailscale-mss = lib.mkIf config.networking.nftables.enable {
    family = "inet";
    content = ''
      chain forward {
        type filter hook forward priority mangle; policy accept;
        oifname "tailscale0" tcp flags syn / syn,rst tcp option maxseg size set rt mtu
      }
    '';
  };

  # On Linux, Taildrop files are staged in tailscaled's root-only inbox
  # (/var/lib/tailscale/files/) and never delivered automatically.
  # This service drains the inbox into ~/Downloads as they arrive.
  systemd.services.tailscale-taildrop = {
    description = "Tailscale Taildrop receiver";
    after = [ "tailscaled.service" ];
    wants = [ "tailscaled.service" ];
    wantedBy = [ "multi-user.target" ];
    unitConfig = {
      ConditionPathIsDirectory = "${tailscaleHome}/Downloads";
    };
    serviceConfig = {
      Type = "simple";
      User = tailscaleUser;
      Restart = "on-failure";
      RestartSec = "15s";
      ExecStart = "${config.services.tailscale.package}/bin/tailscale file get --loop --verbose --conflict=rename ${tailscaleHome}/Downloads";
    };
  };
}
