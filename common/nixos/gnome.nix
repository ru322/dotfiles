{ lib, pkgs, ... }:
{
  # Work around GNOME Shell SIGSEGV in ibus_text_destroy (ibus/ibus#2889, #2941)
  # until nixpkgs updates ibus past 1.5.34 (NixOS/nixpkgs#589998).
  nixpkgs.overlays = [
    (_final: prev: {
      ibus =
        if lib.versionOlder prev.ibus.version "1.5.35" then
          prev.ibus.overrideAttrs (old: {
            patches = (old.patches or [ ]) ++ [
              (prev.fetchpatch {
                name = "ibus-fix-attrlist-floating-ref.patch";
                url = "https://github.com/ibus/ibus/commit/5bbe88a1936246185a65f76e58cc85871401e59a.patch";
                hash = "sha256-KSQjOcWTHLC6t2DCGxkOgxVICZwP4k2JEn7Js0c/Spk=";
              })
              (prev.fetchpatch {
                name = "ibus-fix-attrlist-leak.patch";
                url = "https://github.com/ibus/ibus/commit/1a331e695d84fc6bae8f2d11c52d4776df49647b.patch";
                hash = "sha256-D0aTNAKQfzx/CFQQbw/Ljc/OG6Mu2FRjXl4nbLj9vcw=";
              })
            ];
          })
        else
          prev.ibus;
    })
  ];

  services.xserver.enable = true;
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  # Home Manager's dconf settings and GNOME applications need this service.
  programs.dconf.enable = true;
  services.gnome.gnome-keyring.enable = true;

  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  environment.systemPackages = with pkgs; [
    gnome-tweaks
  ];
}
