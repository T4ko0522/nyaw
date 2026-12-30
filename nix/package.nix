{
  lib,
  stdenv,
  rustPlatform,
  nativeBuildInputs,
  buildInputs,
  runtimeLibraries,
  runtimeTools,
  steamAudio,
}:
let
  manifest = builtins.fromTOML (builtins.readFile ../apps/nyaw/Cargo.toml);
in
rustPlatform.buildRustPackage {
  pname = manifest.package.name;
  inherit (manifest.workspace.package) version;

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../.cargo
      ../apps/nyaw
      ../assets
      ../locales
      ../packages/libpanther
      ../LICENSE-BRAND
    ];
  };
  cargoRoot = "apps/nyaw";
  buildAndTestSubdir = "apps/nyaw";
  cargoLock.lockFile = ../apps/nyaw/Cargo.lock;
  cargoBuildFlags = [ "--bin=nyaw" ];
  cargoTestFlags = [ "--bin=nyaw" ];

  inherit nativeBuildInputs buildInputs;

  # Steam Audio は build.rs でダウンロードせず、固定した SDK から配置する。
  env.PANTHER_SKIP_PHONON = "1";
  preBuild = ''
    export NYAW_BUNDLED_PLUGINS="$PWD/apps/nyaw/plugins/extras"
    $CXX -std=c++17 -O2 -fvisibility=hidden -fPIC -shared \
      apps/nyaw/installer/openxr-qr/layer.cpp -lvulkan -o libnyaw_qr.so
  '';
  postCheck = ''
    $CXX -std=c++17 apps/nyaw/installer/openxr-qr/tests.cpp -lvulkan -o test-openxr-qr
    ./test-openxr-qr
  '';

  installPhase = ''
    runHook preInstall

    release=target/${stdenv.hostPlatform.rust.cargoShortTarget}/$cargoBuildType
    app=$out/lib/nyaw
    installer=apps/nyaw/installer
    install -Dm755 "$release/nyaw" "$app/nyaw"
    install -m644 -t "$app" "$release"/fcitx5-panther{,-desktop}.so
    install -Dm644 -t "$app/openxr-qr" libnyaw_qr.so "$installer/openxr-qr/nyaw.json"
    unzip -p ${steamAudio.sdk} steamaudio/lib/linux-x64/libphonon.so > "$app/libphonon.so"
    patchelf --set-rpath "${lib.makeLibraryPath steamAudio.runtimeLibraries}" "$app/libphonon.so"

    makeWrapper "$app/nyaw" "$out/bin/nyaw" \
      --suffix PATH : "${lib.makeBinPath runtimeTools}"

    install -Dm644 -t "$out/share/applications" "$installer/nyaw.desktop"
    install -Dm644 -t "$out/share/mime/packages" "$installer/nyaw-plugin.xml"
    icons=$out/share/icons/hicolor/scalable
    install -Dm644 -t "$icons/apps" assets/icons/nyaw.svg
    install -Dm644 assets/icons/nyaw-plugin.svg "$icons/mimetypes/application-x-nyaw-plugin.svg"

    docs=$out/share/doc/nyaw
    install -Dm644 apps/nyaw/LICENSE "$docs/LICENSE-MPL"
    install -m644 -t "$docs" LICENSE-BRAND packages/libpanther/LICENSE-{MIT,APACHE}
    unzip -p ${steamAudio.sdk} steamaudio/THIRDPARTY.md > "$docs/steamaudio-THIRDPARTY.md"

    runHook postInstall
  '';

  # 実行時に読み込むライブラリーの検索先は子プロセスに引き継がせない。
  postFixup = ''
    patchelf --add-rpath "${lib.makeLibraryPath runtimeLibraries}" "$out/lib/nyaw/nyaw"
  '';

  meta = {
    description = "VR overlay for OpenVR and OpenXR";
    homepage = "https://nyaw.chanfoo.net";
    license = lib.licenses.mpl20;
    mainProgram = "nyaw";
    platforms = [ "x86_64-linux" ];
  };
}
