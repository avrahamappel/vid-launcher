{ lib
, stdenv
, androidenv
, autoPatchelfHook
, copyDesktopItems
, makeDesktopItem
, makeWrapper
, mkShell
, libxkbcommon
, bacon
, cargo
, clippy
, ffmpeg
, jdk
, just
, rustc
, rustfmt
, rust-analyzer
, rust-bin
, vulkan-loader
, wayland
, pkg-config
, rustPlatform
, version ? null
}:

let
  androidTargets = [
    "aarch64-linux-android" # (64-bit ARM, used by most modern devices)
    # "armv7-linux-androideabi" # (32-bit ARM, more supported)
    # "x86_64-linux-android" # (for Android emulators)
  ];

  rust-toolchain = rust-bin.stable.latest.default.override {
    extensions = [ "rust-src" ];
    targets = androidTargets;
  };

  cargoData = fromTOML (builtins.readFile ./Cargo.toml);
  crateName = cargoData.package.name;

  nativeBuildInputs = [
    pkg-config
  ];

  dlopenLibraries = [
    libxkbcommon
    vulkan-loader
    wayland
  ];

  dlopenLibraryPath = lib.makeLibraryPath dlopenLibraries;

  title = "Random Vid Launcher";

  cargoDeps = rustPlatform.importCargoLock {
    lockFile = ./Cargo.lock;
  };

  buildToolsVersion = "36.0.0";

  androidComposition = androidenv.composeAndroidPackages {
    buildToolsVersions = [ buildToolsVersion ];

    includeNDK = true;
  };

  devShell = mkShell rec {
    packages = [
      androidComposition.androidsdk
      bacon
      ffmpeg
      jdk
      just
      rust-toolchain
      rust-analyzer
    ] ++ nativeBuildInputs;

    LD_LIBRARY_PATH = dlopenLibraryPath;
    RUST_BACKTRACE = 1;
    VID_LAUNCHER_TITLE = "${title} (DEBUG)";

    TARGETS = androidTargets;

    ANDROID_HOME = "${androidComposition.androidsdk}/libexec/android-sdk";
    ANDROID_NDK_ROOT = "${ANDROID_HOME}/ndk-bundle";
    ANDROID_NDK_BIN = "${ANDROID_HOME}/ndk/${androidComposition.ndk-bundle.version}/toolchains/llvm/prebuilt/linux-x86_64/bin";
    GRADLE_OPTS = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${ANDROID_HOME}/build-tools/${buildToolsVersion}/aapt2";
    JAVA_HOME = "${jdk.home}";
  };
in

rustPlatform.buildRustPackage {
  pname = crateName;
  inherit version;

  src = lib.cleanSource ./.;

  inherit cargoDeps;

  nativeBuildInputs = nativeBuildInputs ++ [
    autoPatchelfHook
    copyDesktopItems
    makeWrapper
  ];

  appendRunpaths = [ dlopenLibraryPath ];

  buildInputs = [
    libxkbcommon
    vulkan-loader
    wayland
    stdenv.cc.cc
  ];

  VID_LAUNCHER_TITLE = title;

  desktopItems = [
    (makeDesktopItem {
      name = crateName;
      desktopName = title;
      exec = crateName;
      icon = "video-x-generic";
      terminal = false;
      categories = [ "AudioVideo" "Player" ];
    })
  ];

  postFixup = ''
    wrapProgram $out/bin/${crateName} --prefix PATH : ${lib.makeBinPath [
      ffmpeg
    ]}
  '';

  passthru = {
    inherit devShell;
  };
}
