{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkIf mkOption types;

  cfg = config.programs.helium;
  policyFormat = pkgs.formats.json { };
in
{
  options.programs.helium = {
    enable = lib.mkEnableOption "Chromium policies for Helium";

    policies = mkOption {
      type = types.attrsOf policyFormat.type;
      default = { };
      example = {
        DefaultSearchProviderEnabled = true;
        DefaultSearchProviderSearchURL = "https://duckduckgo.com/?q={searchTerms}";
      };
      description = ''
        Mandatory Chromium policies for Helium. These settings are locked
        and users cannot change them in the browser.

        See the [Chrome Enterprise documentation](https://chromeenterprise.google/policies/)
        for a list of available policies. Check that each policy is supported
        on Linux and by your version of Helium.
      '';
    };

    recommendedPolicies = mkOption {
      type = types.attrsOf policyFormat.type;
      default = { };
      example = {
        SearchSuggestEnabled = true;
      };
      description = ''
        Recommended Chromium policies for Helium. These settings provide
        defaults that users can change in the browser.

        See the [Chrome Enterprise documentation](https://chromeenterprise.google/policies/)
        for policies that support setting a recommended value on Linux.
      '';
    };
  };

  config = mkIf cfg.enable {
    environment.etc = {
      "chromium/policies/managed/helium.json" = mkIf (cfg.policies != { }) {
        source = policyFormat.generate "helium-policies.json" cfg.policies;
      };

      "chromium/policies/recommended/helium.json" = mkIf (cfg.recommendedPolicies != { }) {
        source = policyFormat.generate "helium-recommended-policies.json" cfg.recommendedPolicies;
      };
    };
  };
}
