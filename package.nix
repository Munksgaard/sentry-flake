{
  lib,
  stdenvNoCC,
  fetchurl,
  makeWrapper,
  nodejs_24,
}:

let
  version = "0.38.0";
in
stdenvNoCC.mkDerivation {
  pname = "sentry";
  inherit version;

  # The npm release is already bundled and has no package dependencies. Using
  # it avoids rebuilding upstream's Bun/Node SEA release pipeline in Nix.
  src = fetchurl {
    url = "https://registry.npmjs.org/sentry/-/sentry-${version}.tgz";
    hash = "sha256-2Z+fZdu0PwjB2mju8av7dsAtPrA4zVX75BprYFoNKao=";
  };

  sourceRoot = "package";
  nativeBuildInputs = [ makeWrapper ];

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/libexec/sentry" "$out/bin" "$out/share/licenses/sentry"
    cp -R dist package.json "$out/libexec/sentry/"
    cp LICENSE.md "$out/share/licenses/sentry/"
    makeWrapper ${nodejs_24}/bin/node "$out/bin/sentry" \
      --add-flags "$out/libexec/sentry/dist/bin.cjs"

    runHook postInstall
  '';

  meta = {
    description = "Sentry CLI for developers and AI agents";
    homepage = "https://cli.sentry.dev";
    changelog = "https://github.com/getsentry/cli/releases/tag/${version}";
    license = lib.licenses.fsl11Asl20;
    mainProgram = "sentry";
    platforms = lib.platforms.unix;
  };
}
