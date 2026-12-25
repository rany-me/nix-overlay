{
  cmake,
  fetchFromGitHub,
  gettext,
  lib,
  pkg-config,
  stdenv,
  systemd,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "anope";
  version = "2.0.21";

  src = fetchFromGitHub {
    owner = "anope";
    repo = "anope";
    rev = finalAttrs.version;
    hash = "sha256-cJmyeoG2S9alCQaoQ4BXO8T7V9FIaENpCtxhfbI9j9U=";
  };

  nativeBuildInputs = [
    cmake
    gettext
  ]
  ++ lib.optionals stdenv.hostPlatform.isLinux [ pkg-config ];

  buildInputs = lib.optionals stdenv.hostPlatform.isLinux [ systemd ];

  patches = [ ./patches/0001-systemd-notifications.patch ];

  cmakeFlags = [
    "-DINSTDIR=${placeholder "out"}"
    (lib.cmakeBool "USE_SYSTEMD" stdenv.hostPlatform.isLinux)
  ];

  meta = {
    description = "Set of IRC services";
    homepage = "https://www.anope.org/";
    license = lib.licenses.gpl2Only;
    mainProgram = "services";
    platforms = lib.platforms.unix;
  };
})
