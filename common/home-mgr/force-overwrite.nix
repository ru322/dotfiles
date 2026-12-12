{ lib, ... }:
{
  # Always overwrite existing files managed by Home Manager instead of
  # requiring `-b` on `home-manager switch`. Because `xdg.*File` and module
  # outputs merge into `home.file`, forcing `true` here covers all managed files.
  options.home.file = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        config.force = lib.mkForce true;
      }
    );
  };
}
