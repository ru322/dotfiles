{ pkgs, ... }:
{
  programs.lutris = {
    enable = true;
    extraPackages = with pkgs; [
      gamescope
      umu-launcher
      winetricks
    ];
    protonPackages = with pkgs; [
      proton-ge-bin
    ];
    winePackages = with pkgs; [
      wineWow64Packages.stagingFull
    ];
  };

  home.packages = with pkgs; [
    protontricks
    umu-launcher
    unar
    wineWow64Packages.stagingFull
    winetricks
  ];
}
