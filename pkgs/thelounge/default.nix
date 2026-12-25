{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchYarnDeps,
  nodejs-slim,
  yarn,
  fixup-yarn-lock,
  npmHooks,
  nixosTests,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "thelounge";
  version = "4.5.2";

  src = fetchFromGitHub {
    owner = "thelounge";
    repo = "thelounge";
    rev = "v${finalAttrs.version}";
    hash = "sha256-E3QDmvUQlzmVCWUgzwVpWddFklWqywZG3/WAr1uVf0U=";
  };

  patches = [ ./dependencies.patch ];

  # Use the NixOS module's state directory by default.
  postPatch = ''
    echo /var/lib/thelounge > .thelounge_home
    cp ${./yarn.lock} yarn.lock

    # Allow setting package path for the NixOS module.
    substituteInPlace server/config.ts \
      --replace-fail 'return path.join(this.#homePath, "packages");' \
      'return process.env.THELOUNGE_PACKAGES || path.join(this.#homePath, "packages");'
    substituteInPlace server/plugins/uploader.ts \
      --replace-fail 'import busboy, {BusboyHeaders} from "@fastify/busboy";' \
      'import busboy, {BusboyHeaders, BusboyInstance} from "@fastify/busboy";' \
      --replace-fail 'import fileType from "file-type";' \
      'import {fileTypeFromBuffer} from "file-type";' \
      --replace-fail 'let busboyInstance: busboy | null | undefined;' \
      'let busboyInstance: BusboyInstance | null | undefined;' \
      --replace-fail 'const file = await fileType.fromBuffer(buffer);' \
      'const file = await fileTypeFromBuffer(buffer);'
  '';

  offlineCache = fetchYarnDeps {
    yarnLock = ./yarn.lock;
    hash = "sha256-PBRhWg3Ewb757hW0cIIREeaGLwXpk5lDg3q1e/joPaA=";
  };

  nativeBuildInputs = [
    nodejs-slim
    nodejs-slim.npm
    yarn
    fixup-yarn-lock
    npmHooks.npmInstallHook
  ];

  configurePhase = ''
    runHook preConfigure

    export HOME="$PWD"

    fixup-yarn-lock yarn.lock
    yarn config --offline set yarn-offline-mirror ${finalAttrs.offlineCache}
    yarn install --offline --frozen-lockfile --ignore-platform --ignore-scripts --no-progress --non-interactive
    patchShebangs node_modules

    runHook postConfigure
  '';

  buildPhase = ''
    runHook preBuild

    NODE_ENV=production yarn build

    runHook postBuild
  '';

  # `npm prune` fails or hangs, so Yarn reinstalls without the dev dependencies.
  preInstall = ''
    yarn install --offline --frozen-lockfile --ignore-platform --ignore-scripts --no-progress --non-interactive --production
    patchShebangs node_modules
  '';

  disallowedReferences = [ nodejs-slim.src ];

  dontNpmPrune = true;

  # Stripping node_modules takes too long.
  dontStrip = true;

  passthru.tests = nixosTests.thelounge;

  meta = {
    description = "Modern, responsive, cross-platform, self-hosted web IRC client";
    homepage = "https://thelounge.chat";
    changelog = "https://github.com/thelounge/thelounge/releases/tag/v${finalAttrs.version}";
    maintainers = with lib.maintainers; [
      winter
    ];
    license = lib.licenses.mit;
    inherit (nodejs-slim.meta) platforms;
    mainProgram = "thelounge";
  };
})
