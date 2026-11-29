{
  pkgs,
  lib,
  config,
  ...
}:
let
  inherit (lib) mkOption;

  cfg = config.programs.dux-shell;
  jsonFormat = pkgs.formats.json { };
in
{
  options.programs.dux-shell = {
    settings = mkOption {
      inherit (jsonFormat) type;
      default = { };
      description = "dms settings";
    };
    session = mkOption {
      inherit (jsonFormat) type;
      default = { };
      description = "dms session";
    };
  };

  config = {
    xdg.stateFile."dms/session.json" = {
      source = jsonFormat.generate "session.json" cfg.session;
    };

    xdg.configFile."dms/settings.json" = {
      source = jsonFormat.generate "settings.json" cfg.settings;
    };
  };
}
