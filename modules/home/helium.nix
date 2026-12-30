{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkIf mkOption types;

  cfg = config.programs.helium;
  prefsFormat = pkgs.formats.json { };
  prefsFile = prefsFormat.generate "helium-preferences.json" cfg.preferences;
in
{
  options.programs.helium = {
    enable = lib.mkEnableOption "Helium";

    package = lib.mkPackageOption pkgs "helium" {
      extraDescription = "The package must support overriding `commandLineArgs`.";
    };

    commandLineArgs = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [
        "--ozone-platform=wayland"
        "--force-dark-mode"
        "--start-maximized"
      ];
      description = ''
        List of command-line arguments to pass to Helium.

        For a list of common switches, see
        [Chrome switches](https://chromium.googlesource.com/chromium/src/+/refs/heads/main/chrome/common/chrome_switches.h).
      '';
    };

    extensions = mkOption {
      type = types.attrsOf prefsFormat.type;
      default = { };
      example = {
        "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" = {
          external_crx = "/path/to/extension.crx";
          external_version = "1.0";
        };
      };
      description = ''
        Attribute set of Helium extensions to install, keyed by extension ID.
        You can find the ID in the extension's URL on the
        [Chrome Web Store](https://chromewebstore.google.com/).

        To install an extension from a local file, set `external_crx` and
        `external_version`. To use an update manifest, set `external_update_url`.
        See the [Chrome documentation](https://developer.chrome.com/docs/extensions/how-to/distribute/install-extensions)
        for details.
      '';
    };

    preferences = mkOption {
      type = types.attrsOf prefsFormat.type;
      default = { };
      example = {
        homepage = "https://example.com";
        browser.show_home_button = true;
        download.prompt_for_download = true;
      };
      description = ''
        Preferences to set in Helium's `Default` profile.
        Users can change these settings in the browser. Home Manager reapplies
        the declared values on each activation and preserves other preferences.

        See the [Chromium preference names](https://raw.githubusercontent.com/chromium/chromium/main/chrome/common/pref_names.h)
        and [Helium patches](https://github.com/imputnet/helium/tree/main/patches/helium)
        for supported preferences.
      '';
    };
  };

  config = mkIf cfg.enable {
    # open the only profile managed by this module
    programs.helium.commandLineArgs = [ "--profile-directory=Default" ];

    home.packages = [
      (cfg.package.override { commandLineArgs = lib.escapeShellArgs cfg.commandLineArgs; })
    ];

    xdg.configFile = lib.mapAttrs' (id: settings: {
      name = "net.imput.helium/External Extensions/${id}.json";
      value.text = builtins.toJSON settings;
    }) cfg.extensions;

    # scuffed prefs merge
    home.activation.helium = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      prefs="${config.xdg.configHome}/net.imput.helium/Default/Preferences"
      if [ -s "$prefs" ]; then
        run ${lib.getExe pkgs.jaq} --output "$prefs" --rawfile nix ${prefsFile} '
          . * ($nix | fromjson)
        ' "$prefs"
      else
        run install -dm700 "$(dirname "$prefs")"
        run install -m600 "${prefsFile}" "$prefs"
      fi
    '';
  };
}
