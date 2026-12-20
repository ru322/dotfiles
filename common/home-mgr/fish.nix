{ ... }:
{
  programs.fish.enable = true;

  xdg.configFile."fish/conf.d/dotfiles.fish".source = ../.config/fish/conf.d/dotfiles.fish;
  xdg.configFile."fish/functions/gcd.fish".source = ../.config/fish/functions/gcd.fish;
}
