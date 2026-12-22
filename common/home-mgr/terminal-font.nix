# Shared terminal font for kitty, alacritty, and herdr-app.
# kitty's point size is the source of truth; herdr-app's is in pixels
# (96 dpi -> 4/3 of the point size).
{ lib, ... }:
{
  options.my.terminalFont = {
    family = lib.mkOption {
      type = lib.types.str;
      default = "UDEV Gothic 35NF";
      description = "Font family used by kitty, alacritty, and herdr-app terminals.";
    };
    sizePt = lib.mkOption {
      type = lib.types.number;
      default = 12;
      description = "Terminal font size in points (kitty's unit at 96 dpi).";
    };
  };
}
