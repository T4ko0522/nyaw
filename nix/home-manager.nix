{ nyaw }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.nyaw;
in
{
  options.programs.nyaw = {
    enable = lib.mkEnableOption "nyaw";
    package = lib.mkOption {
      type = lib.types.package;
      default = nyaw;
      description = "インストールする nyaw パッケージ。";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [ (lib.hm.assertions.assertPlatform "programs.nyaw" pkgs nyaw.meta.platforms) ];
    home.packages = [ cfg.package ];
  };
}
