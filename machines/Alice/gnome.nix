# Alice-only GNOME settings.
#
# The shared GNOME setup (themes, dock, clipboard history, wallpaper
# rotation, shortcuts) lives in common/home-mgr/gnome.nix. Keep only
# desktop-specific power behaviour here.
{ ... }:
{
  # Do not auto-suspend while on AC (long builds and agent runs are common).
  dconf.settings."org/gnome/settings-daemon/plugins/power" = {
    sleep-inactive-ac-type = "nothing";
  };
}
