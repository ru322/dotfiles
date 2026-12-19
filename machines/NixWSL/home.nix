{ pkgs, ... }:
{
  home = rec {
    username = "nixos";
    homeDirectory = "/home/${username}";
    stateVersion = "22.11";
  };
  programs.home-manager.enable = true;

  imports = [
    ../../common/home-mgr/force-overwrite.nix
    ../../common/home-mgr/neovim.nix
    ../../common/home-mgr/dev.nix
    ../../common/home-mgr/libreoffice.nix
    #../../common/home-mgr/sunshine.nix
    #../../common/home-mgr/wl-clipboard.nix
    ../../common/home-mgr/git.nix
    ../../common/home-mgr/tmux.nix
    ../../common/home-mgr/yazi.nix
    ../../common/home-mgr/zsh.nix
    ../../common/home-mgr/fish.nix
    #../../common/home-mgr/nixos-vscoder-server.nix
    #../../common/home-mgr/docker-cli.nix
    ../../common/home-mgr/codex.nix
    ../../common/home-mgr/claude.nix
    ../../common/home-mgr/antigravity.nix
    ../../common/home-mgr/pi.nix
    ../../common/home-mgr/herdr-core.nix
    ../../common/home-mgr/t3code.nix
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
