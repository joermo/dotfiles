{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  wrapGAppsHook3,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  atk,
  cairo,
  cups,
  dbus,
  expat,
  gdk-pixbuf,
  glib,
  gtk3,
  libayatana-appindicator,
  libgbm,
  libGL,
  libgcc,
  libpulseaudio,
  libX11,
  libXcomposite,
  libXdamage,
  libXext,
  libXfixes,
  libXi,
  libXrandr,
  libxcb,
  libxkbcommon,
  nspr,
  nss,
  pango,
  pipewire,
  udev,
  wayland,
}:

let
  # Besides DT_NEEDED, CEF/GTK dlopen these at runtime (xkbcommon-x11, appindicator,
  # PulseAudio, GL, ...), so every library directory goes into every ELF's RUNPATH.
  libs = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    gdk-pixbuf
    glib
    gtk3
    libayatana-appindicator
    libgbm
    libGL
    libgcc
    libpulseaudio
    libX11
    libXcomposite
    libXdamage
    libXext
    libXfixes
    libXi
    libXrandr
    libxcb
    libxkbcommon
    nspr
    nss
    pango
    pipewire
    udev
    wayland
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "wizardchat";
  version = "26.12.10";

  __structuredAttrs = true;
  strictDeps = true;

  src = fetchurl {
    url = "https://gitlab.com/api/v4/projects/88253244/packages/generic/wizardchat-desktop/v${finalAttrs.version}/wizardchat-${finalAttrs.version}-linux-x86_64.tar.gz";
    hash = "sha256-otHubO2YHOoTB7Gd2yBnQqhITNb99sslkJBynRZVhgY=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    wrapGAppsHook3
  ];

  buildInputs = libs;

  autoPatchelfFlags = [ "--preserve-origin" ];
  appendRunpaths = [ (lib.makeLibraryPath libs) ];

  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;
  # Prebuilt Chromium/CEF binaries; stripping is unnecessary and risks breaking them.
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/lib $out/share
    install -Dm755 usr/bin/wizardchat-desktop $out/bin/wizardchat-desktop
    cp -a usr/lib/wizardchat $out/lib/
    cp -a usr/share/applications usr/share/icons usr/share/metainfo $out/share/

    runHook postInstall
  '';

  passthru.updateScript = ./update.sh;

  meta = {
    description = "Simple, secure, magical Matrix client";
    homepage = "https://wizardchat.org";
    downloadPage = "https://wizardchat.org";
    changelog = "https://gitlab.com/wizardchat/wizardchat/-/releases/v${finalAttrs.version}";
    license = lib.licenses.agpl3Only;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "wizardchat-desktop";
    platforms = [ "x86_64-linux" ];
  };
})
