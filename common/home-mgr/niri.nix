{ pkgs, ... }:
{
  imports = [ ./termfilechooser.nix ];

  home.pointerCursor = {
    enable = true;
    package = pkgs.adwaita-icon-theme;
    name = "Adwaita";
    size = 24;
    gtk.enable = true;
    x11.enable = true;
  };

  # fcitx5 forwards keys with the group layout; see common/home-mgr/hazkey.nix
  # for the matching fcitx5/profile. Read-only: configtool can't save.
  xdg.configFile."fcitx5/config".text = ''
    [Behavior]
    ActiveByDefault=False

    [Hotkey/TriggerKeys]
    0=Zenkaku_Hankaku
    1=Control+space
  '';

  # GTK/libadwaita apps read the dark preference from dconf even outside GNOME.
  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";
}
