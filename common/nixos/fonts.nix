# Common fonts configuration
{ pkgs, ... }:

let
  texliveFonts = pkgs.texliveInfraOnly.withPackages (ps: [ ps.haranoaji ]);
in

{
  fonts = {
    packages = with pkgs; [
      texliveFonts.fonts
      noto-fonts-cjk-serif
      noto-fonts-cjk-sans
      noto-fonts-color-emoji
      hack-font
      hackgen-nf-font
      nerd-fonts."m+"
      azuki
      orbitron
      # Free substitutes for Microsoft Symbol and MathType's MT Extra, which are
      # proprietary and absent from nixpkgs. Aliased below.
      symbola
      stix-two
    ];
    fontDir.enable = true;
    fontconfig = {
      aliases = {
        "Symbol" = {
          default = [ "Symbola" ];
        };
        "MT Extra" = {
          default = [ "STIX Two Math" ];
        };
      };
      defaultFonts = {
        serif = [ "Harano Aji Mincho" ];
        sansSerif = [ "Harano Aji Gothic" ];
        monospace = [ "HackGen Console NF" ];
        emoji = [ "Noto Color Emoji" ];
      };
    };
  };
}
