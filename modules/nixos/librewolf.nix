{
  config,
  pkgs,
  lib,
  ...
}:
let
  inherit (lib) mkIf mkOption;

  cfg = config.programs.librewolf;
  policyFormat = pkgs.formats.json { };
in
{
  options.programs.librewolf = {
    enable = lib.mkEnableOption "Enable LibreWolf";

    policies = mkOption {
      inherit (policyFormat) type;
      default = { };
    };
  };

  config = mkIf cfg.enable {
    programs.firefox = {
      enable = true;
      package = pkgs.librewolf;
      inherit (cfg) policies;
    };

    environment.etc."firefox/policies/policies.json".target = "librewolf/policies/policies.json";
  };
}
