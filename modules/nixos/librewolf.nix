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
    enable = lib.mkEnableOption "the LibreWolf web browser";

    policies = mkOption {
      inherit (policyFormat) type;
      default = { };
      description = ''
        Group policies to install for LibreWolf.

        See [Mozilla's documentation](https://mozilla.github.io/policy-templates/)
        for a list of available policies. To install extensions declaratively,
        see the `ExtensionSettings` policy.

        LibreWolf may report that your browser is managed by your organisation
        when NixOS installs these policies.
      '';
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
