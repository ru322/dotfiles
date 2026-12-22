{ lib, pkgs, ... }:
let
  yaziChooser = pkgs.writeShellScript "yazi-termfilechooser" ''
    export TERMCMD="${lib.getExe pkgs.alacritty} --title termfilechooser -e"
    export PATH="${lib.makeBinPath [ pkgs.yazi ]}:$PATH"
    exec ${pkgs.xdg-desktop-portal-termfilechooser}/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh "$@"
  '';
in
{
  # Used by xdg-desktop-portal-termfilechooser (enabled in common/nixos/gnome.nix
  # and common/nixos/niri.nix).
  xdg.configFile."xdg-desktop-portal-termfilechooser/config".text = ''
    [filechooser]
    cmd=${yaziChooser}
    default_dir=$HOME
    open_mode=suggested
    save_mode=suggested
  '';
}
