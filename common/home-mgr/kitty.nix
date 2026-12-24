{ config, ... }:
{
  imports = [ ./terminal-font.nix ];

  programs.kitty = {
    enable = true;
    font.name = config.my.terminalFont.family;
    font.size = config.my.terminalFont.sizePt;
    themeFile = "Solarized8_Dark";
    settings = {
      # Align with alacritty's solarized_dark foreground/cursor.
      foreground = "#839496";
      cursor = "#839496";
      background_opacity = "0.8";
      window_padding_width = "8";
      hide_window_decorations = "yes";

      # Horizontal powerline tabs on top (Solarized Dark palette).
      tab_bar_edge = "top";
      tab_bar_style = "powerline";
      tab_powerline_style = "round";
      tab_bar_align = "left";
      tab_bar_min_tabs = "1";
      tab_bar_show_new_tab_button = "yes";
      tab_bar_margin_width = "8";
      tab_bar_margin_height = "4 0";
      active_tab_background = "#268bd2";
      active_tab_foreground = "#002b36";
      inactive_tab_background = "#073642";
      inactive_tab_foreground = "#839496";
      active_tab_font_style = "bold";
      tab_activity_symbol = "\"● \"";
      tab_title_max_length = "26";
      tab_title_template = "\" {index} {title}\"";
      cursor_shape = "beam";
      remember_window_size = "no";
    };
    keybindings = {
      "ctrl+shift+t" = "new_tab_with_cwd";
      "ctrl+shift+enter" = "new_window_with_cwd";
      "ctrl+page_up" = "previous_tab";
      "ctrl+page_down" = "next_tab";
    };
  };
}
