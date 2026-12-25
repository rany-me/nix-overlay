{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchPypi,
  python3,
  autoPatchelfHook,
  makeWrapper,
  ffmpeg,
  zlib,
  libGL,
  libX11,
  bzip2,
  freetype,
  libuuid,
  openal,
}:
let
  goodconf = python3.pkgs.buildPythonPackage {
    pname = "goodconf";
    version = "7.1.0";
    pyproject = true;
    src = fetchPypi {
      pname = "goodconf";
      version = "7.1.0";
      hash = "sha256-sAD92T6TEldkhSO8LBWjJAbFQiOTay/MynZ8ualLE/k=";
    };
    build-system = with python3.pkgs; [
      hatchling
      hatch-vcs
    ];
    dependencies = with python3.pkgs; [
      pydantic
      pydantic-settings
      ruamel-yaml
    ];
    doCheck = false;
  };
  # Discovery identifiers and command topics depend on this library version.
  haMqttDiscoverable = python3.pkgs.ha-mqtt-discoverable.overridePythonAttrs {
    version = "0.23.0";
    src = fetchPypi {
      pname = "ha_mqtt_discoverable";
      version = "0.23.0";
      hash = "sha256-DzGWY2tUhnEMaDX77r1LDL5p0O4jXUC8cxRqq/UijoE=";
    };
    # Upstream's postPatch targets a newer pyproject.toml.
    postPatch = "";
  };
  python = python3.withPackages (
    ps: with ps; [
      goodconf
      haMqttDiscoverable
      loguru
      paho-mqtt
      pydantic
      python-dotenv
      requests
      typing-extensions
      pydub
    ]
  );
  arch = if stdenv.hostPlatform.isx86_64 then "amd64" else "aarch64";
in
stdenv.mkDerivation {
  pname = "hikvision-doorbell";
  version = "3.0.34";
  src = fetchFromGitHub {
    owner = "pergolafabio";
    repo = "Hikvision-Addons";
    rev = "25230919dacb33800aa84ba90beafb422ee97ee2";
    hash = "sha256-WxzGrMr1Ec7Q7WqunXIWnhnvyvn7Nv7Bb7KgHTT9Fco=";
  };
  patches = [ ./standalone.patch ];
  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];
  buildInputs = [
    stdenv.cc.cc.lib
    zlib
    libGL
    libX11
    bzip2
    freetype
    libuuid
    openal
  ];
  dontBuild = true;
  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/hikvision-doorbell $out/bin
    cp -r hikvision-doorbell/src/. $out/lib/hikvision-doorbell/
    cp -r hikvision-doorbell/lib-${arch} $out/lib/hikvision-doorbell/
    find $out -type f -name '*.so*' -exec patchelf --replace-needed libbz2.so.1 libbz2.so.1.0 {} \;
    makeWrapper ${python}/bin/python $out/bin/hikvision-doorbell \
      --add-flags "$out/lib/hikvision-doorbell/main.py" \
      --set HIKVISION_SDK_LIBRARY "$out/lib/hikvision-doorbell/lib-${arch}/libhcnetsdk.so" \
      --prefix LD_LIBRARY_PATH : "$out/lib/hikvision-doorbell/lib-${arch}" \
      --prefix PATH : ${lib.makeBinPath [ ffmpeg ]} \
      --set PYTHONUNBUFFERED 1
    runHook postInstall
  '';
  meta = {
    description = "Hikvision doorbell MQTT bridge";
    homepage = "https://github.com/pergolafabio/Hikvision-Addons";
    license = lib.licenses.unfree;
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    mainProgram = "hikvision-doorbell";
  };
}
