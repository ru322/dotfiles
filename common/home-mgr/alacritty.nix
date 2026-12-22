{ config, pkgs, ... }:
{
  imports = [ ./terminal-font.nix ];

  programs.alacritty = {
    enable = true;
    theme = "solarized_dark";
    settings = {
      terminal.shell.program = "${pkgs.tmux}/bin/tmux";
      font = {
        normal.family = config.my.terminalFont.family;
        size = config.my.terminalFont.sizePt;
      };
      window = {
        opacity = 0.8;
        padding = {
          x = 8;
          y = 8;
        };
        dynamic_padding = true;
        decorations = "None";
      };
      cursor.style.shape = "Beam";
    };
  };
}
