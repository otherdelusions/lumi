{
  pkgs,
  lib,
  config,
  ...
}:
let
  inherit (lib) mkIf mkOption;

  cfg = config.programs.dux-shell;
  jsonFormat = pkgs.formats.json { };
in
{
  options.programs.dux-shell = {
    enable = lib.mkEnableOption "HM config of Dux Shell";

    settings = mkOption {
      inherit (jsonFormat) type;
      default = { };
      description = "Settings written to {file}`$XDG_CONFIG_HOME/dms/settings.json`.";
    };

    session = mkOption {
      inherit (jsonFormat) type;
      default = { };
      description = "Session data written to {file}`$XDG_STATE_HOME/dms/session.json`.";
    };
  };

  config = mkIf cfg.enable {
    xdg.stateFile."dms/session.json" = {
      source = jsonFormat.generate "session.json" cfg.session;
    };

    xdg.configFile."dms/settings.json" = {
      source = jsonFormat.generate "settings.json" cfg.settings;
    };
  };
}
