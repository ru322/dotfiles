{ lib, pkgs, ... }:
{
  home = rec {
    username = "koyama";
    homeDirectory = "/home/${username}";
    stateVersion = "22.11";
  };
  programs.home-manager.enable = true;

  # Keep SSH available while GNOME blanks and locks the screen normally.
  dconf.settings = {
    "org/gnome/settings-daemon/plugins/power" = {
      sleep-inactive-ac-type = "nothing";
      sleep-inactive-battery-type = "nothing";
    };
    "org/gnome/desktop/session".idle-delay = lib.hm.gvariant.mkUint32 300;
    "org/gnome/desktop/screensaver" = {
      lock-enabled = true;
      lock-delay = lib.hm.gvariant.mkUint32 0;
    };
  };

  imports = [
    ../../common/home-mgr/force-overwrite.nix
    ../../common/home-mgr/neovim.nix
    ../../common/home-mgr/dev.nix
    ../../common/home-mgr/desktop.nix
    ../../common/home-mgr/libreoffice.nix
    #../../common/home-mgr/sunshine.nix
    ../../common/home-mgr/wl-clipboard.nix
    ../../common/home-mgr/git.nix
    ../../common/home-mgr/tmux.nix
    ../../common/home-mgr/yazi.nix
    ../../common/home-mgr/yazi-gvfs.nix
    ../../common/home-mgr/zsh.nix
    ../../common/home-mgr/fish.nix
    #../../common/home-mgr/nixos-vscoder-server.nix
    #../../common/home-mgr/docker-cli.nix
    ../../common/home-mgr/codex.nix
    ../../common/home-mgr/pi.nix
    ../../common/home-mgr/chatgpt.nix
    ../../common/home-mgr/gnome.nix
    ../../common/home-mgr/discord.nix
    ../../common/home-mgr/steam.nix
    ../../common/home-mgr/steam-run.nix
    ../../common/home-mgr/obsidian.nix
    ../../common/home-mgr/unity.nix
  ];

  # Hyprland config
  #xdg.configFile."hypr" = {
  #  source = ../../common/.config/hypr;
  #  recursive = true;
  #};

  #home.packages = with pkgs; [
  #  vscode
  #];
}
