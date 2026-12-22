{ pkgs, ... }:
{
  home.packages = [ pkgs.starship ];

  programs.fish = {
    enable = true;
    interactiveShellInit = ''
      dotfiles_init_starship
    '';
  };

  xdg.configFile."starship.toml".source = ../.config/starship.toml;
  xdg.configFile."fish/conf.d/dotfiles.fish".source = ../.config/fish/conf.d/dotfiles.fish;
  xdg.configFile."fish/functions/dotfiles_init_starship.fish".source =
    ../.config/fish/functions/dotfiles_init_starship.fish;
  xdg.configFile."fish/functions/gcd.fish".source = ../.config/fish/functions/gcd.fish;
}
