{ lib, pkgs, ... }:
let
  patchedIbus = pkgs.ibus.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      (pkgs.fetchpatch {
        name = "ibus-fix-attrlist-floating-ref.patch";
        url = "https://github.com/ibus/ibus/commit/5bbe88a1936246185a65f76e58cc85871401e59a.patch";
        hash = "sha256-KSQjOcWTHLC6t2DCGxkOgxVICZwP4k2JEn7Js0c/Spk=";
      })
      (pkgs.fetchpatch {
        name = "ibus-fix-attrlist-leak.patch";
        url = "https://github.com/ibus/ibus/commit/1a331e695d84fc6bae8f2d11c52d4776df49647b.patch";
        hash = "sha256-D0aTNAKQfzx/CFQQbw/Ljc/OG6Mu2FRjXl4nbLj9vcw=";
      })
    ];
  });
in
{
  # Work around GNOME Shell SIGSEGV in ibus_text_destroy (ibus/ibus#2889, #2941)
  # until nixpkgs updates ibus past 1.5.34 (NixOS/nixpkgs#589998).
  system.replaceDependencies.replacements =
    lib.optionals (lib.versionOlder pkgs.ibus.version "1.5.35")
      [
        {
          oldDependency = pkgs.ibus;
          newDependency = patchedIbus;
        }
      ];

  services.xserver.enable = true;
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  # File chooser runs yazi in alacritty (configured in common/home-mgr/termfilechooser.nix).
  # Defining xdg.portal.config.gnome shadows gnome-session's gnome-portals.conf,
  # so keep its default and Secret mappings alongside the FileChooser override.
  xdg.portal = {
    extraPortals = [ pkgs.xdg-desktop-portal-termfilechooser ];
    config.gnome = {
      default = [
        "gnome"
        "gtk"
      ];
      "org.freedesktop.impl.portal.Secret" = [
        "oo7-portal"
        "gnome-keyring"
      ];
      "org.freedesktop.impl.portal.FileChooser" = [ "termfilechooser" ];
    };
  };

  # Home Manager's dconf settings and GNOME applications need this service.
  programs.dconf.enable = true;
  services.gnome.gnome-keyring.enable = true;

  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  environment.systemPackages = with pkgs; [
    gnome-tweaks
  ];
}
