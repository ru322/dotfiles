{ pkgs, ... }:
let
  lutrisWithDeps = pkgs.lutris.override {
    extraPkgs =
      p: with p; [
        gamescope
        umu-launcher
        wineWow64Packages.stagingFull
        winetricks
      ];
  };
in
{
  home.packages = with pkgs; [
    lutrisWithDeps
    protontricks
    umu-launcher
    unar
    wineWow64Packages.stagingFull
    winetricks
  ];
}
