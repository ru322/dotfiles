{ config, ... }:
{
  imports = [ ./terminal-font.nix ];

  programs.alacritty = {
    enable = true;
    theme = "tokyo_night";
    settings = {
      font = {
        normal.family = config.my.terminalFont.family;
        size = config.my.terminalFont.sizePt;
      };
      window = {
        opacity = 1.0;
        padding = {
          x = 8;
          y = 8;
        };
        decorations = "Full";
      };
      cursor.style.shape = "Beam";
    };
  };
}
