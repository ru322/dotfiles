{ lib, pkgs, ... }:
let
  videoMimeTypes = [
    "video/3gp"
    "video/3gpp"
    "video/3gpp2"
    "video/avi"
    "video/divx"
    "video/dv"
    "video/fli"
    "video/flv"
    "video/mp2t"
    "video/mp4"
    "video/mp4v-es"
    "video/mpeg"
    "video/mpeg-system"
    "video/msvideo"
    "video/ogg"
    "video/quicktime"
    "video/vnd.divx"
    "video/vnd.mpegurl"
    "video/vnd.rn-realvideo"
    "video/webm"
    "video/x-anim"
    "video/x-avi"
    "video/x-flc"
    "video/x-fli"
    "video/x-flv"
    "video/x-m4v"
    "video/x-matroska"
    "video/x-mpeg"
    "video/x-mpeg-system"
    "video/x-mpeg2"
    "video/x-ms-asf"
    "video/x-ms-asf-plugin"
    "video/x-ms-asx"
    "video/x-ms-wm"
    "video/x-ms-wmv"
    "video/x-ms-wmx"
    "video/x-ms-wvx"
    "video/x-msvideo"
    "video/x-nsv"
    "video/x-ogm"
    "video/x-ogm+ogg"
    "video/x-theora"
    "video/x-theora+ogg"
  ];
in
{
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "x-scheme-handler/http" = [ "firefox.desktop" ];
      "x-scheme-handler/https" = [ "firefox.desktop" ];
      "text/html" = [ "firefox.desktop" ];
      "application/xhtml+xml" = [ "firefox.desktop" ];
    }
    // lib.genAttrs videoMimeTypes (_: [ "vlc.desktop" ]);
  };

  # GNOME の「既定のアプリ」変更などで mimeapps.list が通常ファイルとして
  # 書き戻されるため、home-manager switch のたびに backup を要求される。
  xdg.configFile."mimeapps.list".force = true;
  xdg.dataFile."applications/mimeapps.list".force = true;

  fonts.fontconfig.enable = true;

  home.packages = with pkgs; [
    # kitty's font (common/home-mgr/kitty.nix). Home Manager's fontconfig
    # picks this up from the user profile.
    udev-gothic-nf
    godot
    remmina
    yuview
    kdePackages.kate
    kdePackages.dolphin
    moonlight-qt
    spotify-player
    zed-editor
    thorium-reader
    google-chrome
    vlc
    krita
    rpi-imager
  ];
}
