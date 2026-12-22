{ pkgs, ... }:
{
  home = rec {
    username = "koyama";
    homeDirectory = "/home/${username}";
    stateVersion = "22.11";
  };
  programs.home-manager.enable = true;

  imports = [
    ../../common/home-mgr/force-overwrite.nix
    ../../common/home-mgr/neovim.nix
    ../../common/home-mgr/dev.nix
    ../../common/home-mgr/desktop.nix
    ../../common/home-mgr/firefox.nix
    ../../common/home-mgr/libreoffice.nix
    #../../common/home-mgr/sunshine.nix
    ../../common/home-mgr/wl-clipboard.nix
    ../../common/home-mgr/git.nix
    ../../common/home-mgr/tmux.nix
    ../../common/home-mgr/yazi.nix
    ../../common/home-mgr/yazi-gvfs.nix
    ../../common/home-mgr/zsh.nix
    ../../common/home-mgr/fish.nix
    ../../common/home-mgr/ssh.nix
    ../../common/home-mgr/sshfs.nix
    #../../common/home-mgr/nixos-vscoder-server.nix
    #../../common/home-mgr/docker-cli.nix
    ../../common/home-mgr/codex.nix
    ../../common/home-mgr/chatgpt.nix
    ../../common/home-mgr/gnome.nix
    ./gnome.nix
    ../../common/home-mgr/mozc.nix
    ../../common/home-mgr/discord.nix
    ../../common/home-mgr/steam.nix
    ../../common/home-mgr/gaming.nix
    ../../common/home-mgr/minecraft.nix
    ../../common/home-mgr/gimp.nix
    ../../common/home-mgr/obsidian.nix
    ../../common/home-mgr/unity.nix
    ../../common/home-mgr/alacritty.nix
    ../../common/home-mgr/ghostty.nix
    ../../common/home-mgr/kitty.nix
    ../../common/home-mgr/claude.nix
    ../../common/home-mgr/antigravity.nix
    ../../common/home-mgr/pi.nix
    ../../common/home-mgr/herdr.nix
    ../../common/home-mgr/t3code.nix
    ../../common/home-mgr/yuki.nix
    ../../common/home-mgr/matlab.nix
    ../../common/home-mgr/music.nix
    ../../common/home-mgr/steam-run.nix
  ];

  # GNOME-specific desktop tweaks (dconf) live in ./gnome.nix.

  #home.packages = with pkgs; [
  #  vscode
  #];
}
