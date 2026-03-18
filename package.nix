{
  lib,
  stdenv,
  bun,
  fetchFromGitHub,
  fetchurl,
  bun2nixLib,
}:

let
  version = "0.17.0";

  src = fetchFromGitHub {
    owner = "getsentry";
    repo = "cli";
    tag = version;
    hash = "sha256-kTcJCqNhuK01c6JGy4gT05akqNjXrriB8e9S8cVXPh0=";
  };

  # The build requires a pre-generated API schema index. Upstream generates
  # this at build time by fetching an OpenAPI spec from the network, but we
  # pre-fetch it and run the generator offline.
  sentry-api-schema-version = "0.54.0";
  openapi-spec = fetchurl {
    url = "https://raw.githubusercontent.com/getsentry/sentry-api-schema/${sentry-api-schema-version}/openapi-derefed.json";
    hash = "sha256-AolreXPKAtWSdXh9um4QRMQPgR+CeOfyfRHdgmBpGuQ=";
  };

  bunDeps = bun2nixLib.fetchBunDeps {
    inherit src;
    bunNix = ./bun.nix;
  };

  # Public OAuth client ID for Sentry's device flow (RFC 8628).
  # This is a public client identifier, not a secret. It is the same value
  # embedded in the official prebuilt binaries and the npm package.
  sentryClientId = "1d673b81d60ef84c951359c36296972ca6fd41bd8f45acd2d3a783a3b3c28e41";
in
stdenv.mkDerivation {
  pname = "sentry";
  inherit version src;

  nativeBuildInputs = [
    bun
    bun2nixLib.hook
  ];

  inherit bunDeps;

  # Don't use bun2nix's default build/install phases — we have a custom build script
  dontUseBunBuild = true;
  dontUseBunCheck = true;
  dontUseBunInstall = true;

  # Bun-compiled binaries embed JS payload in the ELF; strip destroys it
  dontStrip = true;

  # The generate-api-schema.ts script normally fetches the OpenAPI spec from
  # the network. We patch it to read from a local file instead.
  postPatch = ''
    # Replace the network fetch in generate-api-schema.ts with a local file read
    substituteInPlace script/generate-api-schema.ts \
      --replace-fail 'await fetch(openApiUrl)' \
        'await (async () => ({ ok: true, json: async () => JSON.parse(await Bun.file("${openapi-spec}").text()) }))()'
  '';

  buildPhase = ''
    runHook preBuild

    # Apply upstream's patchedDependencies (bun2nix doesn't handle this automatically)
    patch -p1 -d node_modules/@stricli/core < patches/@stricli%2Fcore@1.2.5.patch

    # Generate the API schema index (offline, using pre-fetched spec)
    bun run script/generate-api-schema.ts

    # Build the standalone binary for the current platform
    SENTRY_CLIENT_ID="${sentryClientId}" bun run script/build.ts --single

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    cp dist-bin/sentry-* $out/bin/sentry

    runHook postInstall
  '';

  meta = {
    description = "Sentry CLI (cli.sentry.dev) — command-line interface for error monitoring and debugging with Sentry";
    longDescription = ''
      The new Sentry CLI for interacting with Sentry from the command line.
      Provides commands for authentication, viewing issues, making API calls,
      and initializing Sentry in your projects.

      Note: this is the newer CLI from cli.sentry.dev, NOT the older sentry-cli
      tool (docs.sentry.io/cli/) which is a separate package in nixpkgs.
    '';
    homepage = "https://cli.sentry.dev";
    changelog = "https://github.com/getsentry/cli/blob/${version}/CHANGELOG.md";
    license = lib.licenses.unfree; # FSL-1.1-Apache-2.0
    maintainers = [ ]; # TODO: add maintainer
    mainProgram = "sentry";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
      "x86_64-darwin"
      "aarch64-darwin"
    ];
  };
}
