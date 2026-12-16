# Japanese input method configuration (fcitx5 + mozc)
{ lib, pkgs, ... }:

{
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    # GNOME does not implement zwp_input_method_v2, so machines running GNOME
    # opt out in their own configuration.
    fcitx5.waylandFrontend = lib.mkDefault true;
    fcitx5.addons = with pkgs; [
      fcitx5-mozc
      fcitx5-gtk
    ];
  };
  environment.sessionVariables = {
    QT_IM_MODULE = "fcitx";
    XMODIFIERS = "@im=fcitx";
    GLFW_IM_MODULE = "ibus";
  };
}
