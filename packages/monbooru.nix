{
  buildGo127Module,
  fetchFromGitHub,
  makeWrapper,
  ffmpeg,
  xdg-utils,
  lib,
  withDesktop ? false,
}:
buildGo127Module (finalAttrs: {
  pname = "monbooru";
  version = "1.25.0";

  src = fetchFromGitHub {
    owner = "monbooru";
    repo = "monbooru";
    tag = "v${finalAttrs.version}";
    hash = "sha256-sIcuiajCFsxGU2KEBup8uxbBAJdqNVEXdHJm2nlUkoM=";
  };

  vendorHash = "sha256-7529npSBAB8bgDDCYzfnwHbQthx8ZxF0LN3v83cOaFQ=";
  subPackages = [ "cmd/monbooru" ];

  env.CGO_ENABLED = 0;

  postPatch = ''
    # Allow group edits to gallery media
    substituteInPlace internal/library/land.go internal/gallery/move.go \
      internal/gallery/cbz_generate.go internal/web/handlers_collection_generate.go \
      --replace-fail '0o755' '0o775'
    substituteInPlace internal/web/handlers_manga.go \
      --replace-fail '0755' '0775'
    substituteInPlace internal/gallery/replace.go internal/gallery/cbz_generate.go \
      --replace-fail '0o644' '0o664'
  ''
  + lib.optionalString withDesktop ''
    substituteInPlace internal/shared/desktop/integration.go \
      --replace-fail 'exe := Program()' 'exe := "${placeholder "out"}/bin/monbooru"'
    # Recognize /nix/store as a packaged installation
    substituteInPlace internal/shared/desktop/integration_linux.go \
      --replace-fail 'strings.HasPrefix(dir, "/usr/")' \
        'strings.HasPrefix(dir, "${builtins.storeDir}/") || strings.HasPrefix(dir, "/usr/")'
  '';

  ldflags = [
    "-s"
    "-w"
    "-X github.com/monbooru/monbooru/internal/web.Version=${finalAttrs.version}"
    "-X github.com/monbooru/monbooru/internal/web.Package=nix"
  ]
  ++ lib.optional withDesktop "-X main.defaultDesktop=true";

  nativeBuildInputs = [ makeWrapper ];

  postInstall = ''
    wrapProgram $out/bin/monbooru \
      --prefix PATH : ${
        lib.makeBinPath ([ (ffmpeg.override { withJxl = true; }) ] ++ lib.optional withDesktop xdg-utils)
      }
  ''
  + lib.optionalString withDesktop ''
    install -Dm644 packaging/monbooru.desktop $out/share/applications/monbooru.desktop
    substituteInPlace $out/share/applications/monbooru.desktop \
      --replace-fail 'Exec=monbooru' "Exec=$out/bin/monbooru"
    for size in 48 64 128 256; do
      install -Dm644 packaging/icons/monbooru-$size.png \
        $out/share/icons/hicolor/''${size}x$size/apps/monbooru.png
    done
  '';

  doCheck = false;
  meta = {
    description = "Self-hosted, booru-style gallery";
    homepage = "https://github.com/monbooru/monbooru";
    changelog = "https://github.com/monbooru/monbooru/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.agpl3Only;
    mainProgram = "monbooru";
  };
})
