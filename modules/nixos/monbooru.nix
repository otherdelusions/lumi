{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkIf mkOption types;

  cfg = config.services.monbooru;
  settingsFormat = pkgs.formats.toml { };
  settingsFile = settingsFormat.generate "monbooru.toml" cfg.settings;
  hasPassword = cfg.passwordFile != null;

  # leave dirs shared with other services alone
  dirs = lib.groupBy (dir: if lib.hasPrefix "${cfg.dataDir}/" dir then "managed" else "external") (
    [
      cfg.settings.paths.data_path
      cfg.settings.paths.model_path
    ]
    ++ map (gallery: gallery.gallery_path) cfg.settings.galleries
  );

  galleryType = types.submodule {
    freeformType = settingsFormat.type;
    options = {
      name = mkOption {
        type = types.strMatching "[A-Za-z0-9_-]+";
        example = "default";
        description = "Name of the gallery.";
      };
      gallery_path = mkOption {
        type = types.externalPath;
        example = "/srv/monbooru/gallery";
        description = "Root directory of the gallery.";
      };
    };
  };
in
{
  options.services.monbooru = {
    enable = lib.mkEnableOption "the Monbooru image gallery";

    package = lib.mkPackageOption pkgs "monbooru" { };

    dataDir = mkOption {
      type = types.externalPath;
      default = "/var/lib/monbooru";
      example = "/srv/monbooru";
      description = "Directory containing {file}`monbooru.toml`, databases, plugins and themes.";
    };

    user = mkOption {
      type = types.str;
      default = "monbooru";
      example = "media";
      description = "User under which Monbooru runs.";
    };

    group = mkOption {
      type = types.str;
      default = "monbooru";
      example = "media";
      description = "Group under which Monbooru runs.";
    };

    openFirewall = mkOption {
      type = types.bool;
      default = false;
      description = "Whether to open the TCP port from {option}`services.monbooru.settings.server.bind_address`.";
    };

    passwordFile = mkOption {
      type = types.nullOr types.path;
      default = null;
      example = "/run/secrets/monbooru-password";
      description = ''
        Path to a file containing a plaintext web UI password.
        The service hashes the password at startup and passes the hash to
        Monbooru through `MONBOORU_AUTH_PASSWORD_HASH`.
      '';
    };

    settings = mkOption {
      default = { };
      example = {
        server.monloader_url = "http://localhost:9000";
        auth.session_lifetime_days = 30;
        log.level = "info";
      };
      description = ''
        Configuration for Monbooru. The service merges these settings into
        {file}`monbooru.toml` at startup.

        See the [Monbooru configuration reference](https://monbooru.github.io/mondocs/advanced/configuration.html#monboorutoml)
        for supported values.
      '';
      type = types.submodule {
        freeformType = settingsFormat.type;

        options = {
          galleries = mkOption {
            type = types.nonEmptyListOf galleryType;
            default = [
              {
                name = "default";
                gallery_path = "${cfg.dataDir}/gallery";
              }
            ];
            description = ''
              List of galleries to index. This replaces the entire gallery
              list in {file}`monbooru.toml` at each service start.
            '';
          };

          server = {
            bind_address = mkOption {
              type = if cfg.openFirewall then types.strMatching ".*:[0-9]+" else types.str;
              default = "127.0.0.1:8080";
              example = "0.0.0.0:8080";
              description = "Address and port on which Monbooru listens, in the form `host:port`.";
            };

            base_url = mkOption {
              type = types.str;
              default = "http://localhost:8080";
              example = "https://monbooru.example.com";
              description = "Base URL of the Monbooru web interface.";
            };
          };

          paths = {
            data_path = mkOption {
              type = types.externalPath;
              default = "${cfg.dataDir}/data";
              defaultText = lib.literalExpression ''"''${cfg.dataDir}/data"'';
              example = "/var/lib/monbooru/data";
              description = "Directory containing the databases and thumbnails.";
            };

            model_path = mkOption {
              type = types.externalPath;
              default = "${cfg.dataDir}/models";
              defaultText = lib.literalExpression ''"''${cfg.dataDir}/models"'';
              example = "/var/lib/monbooru/models";
              description = "Directory containing models for automatic tagging.";
            };
          };
        };
      };
    };
  };

  config = mkIf cfg.enable {
    networking.firewall.allowedTCPPorts = mkIf cfg.openFirewall [
      (lib.toInt (lib.last (lib.splitString ":" cfg.settings.server.bind_address)))
    ];

    systemd = {
      tmpfiles.settings.monbooruDirs = lib.genAttrs ([ cfg.dataDir ] ++ (dirs.managed or [ ])) (_: {
        d = {
          mode = "0750";
          inherit (cfg) user group;
        };
      });

      services.monbooru = {
        description = "Monbooru image gallery";
        wantedBy = [ "multi-user.target" ];
        after = [ "network.target" ];

        preStart = ''
          touch monbooru.toml
          ${lib.getExe pkgs.jaq} --output monbooru.toml --rawfile nix ${settingsFile} '
            . * ($nix | fromtoml)
          ' monbooru.toml
        ''
        + lib.optionalString hasPassword ''
          HASH=$(${lib.getExe cfg.package} -hash-password "$(cat "${cfg.passwordFile}")")
          install -m600 -o "${cfg.user}" -g "${cfg.group}" /dev/null "$RUNTIME_DIRECTORY/auth-env"
          {
            printf 'MONBOORU_AUTH_ENABLE_PASSWORD=true\n'
            printf 'MONBOORU_AUTH_PASSWORD_HASH=%s\n' "$HASH"
          } > "$RUNTIME_DIRECTORY/auth-env"
        '';

        serviceConfig = {
          User = cfg.user;
          Group = cfg.group;
          WorkingDirectory = cfg.dataDir;
          ExecStart = "${lib.getExe cfg.package} -desktop=false";
          Restart = "on-failure";
          RestartSec = "5s";

          RuntimeDirectory = mkIf hasPassword "monbooru";
          RuntimeDirectoryMode = mkIf hasPassword "0750";
          EnvironmentFile = mkIf hasPassword "-%t/monbooru/auth-env";

          UMask = "0027";
          ReadWritePaths = [ cfg.dataDir ] ++ (dirs.external or [ ]);

          CapabilityBoundingSet = "";
          NoNewPrivileges = true;
          ProtectSystem = "strict";
          ProtectHostname = true;
          ProtectClock = true;
          ProtectKernelTunables = true;
          ProtectKernelModules = true;
          ProtectKernelLogs = true;
          ProtectControlGroups = true;
          ProcSubset = "pid";
          ProtectProc = "invisible";
          RestrictNamespaces = true;
          LockPersonality = true;
          RestrictRealtime = true;
          RemoveIPC = true;
          PrivateMounts = true;
          SystemCallArchitectures = "native";
        };
      };
    };

    users.users.monbooru = mkIf (cfg.user == "monbooru") {
      inherit (cfg) group;
      isSystemUser = true;
    };

    users.groups.monbooru = mkIf (cfg.group == "monbooru") { };
  };
}
