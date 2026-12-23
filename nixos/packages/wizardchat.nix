{ lib, stdenv, fetchurl, autoPatchelfHook, wrapGAppsHook3,
  alsa-lib, at-spi2-atk, at-spi2-core, atk, cairo, cups, dbus, expat,
  gdk-pixbuf, glib, gtk3, libayatana-appindicator, libgbm, libGL,
  libpulseaudio, libX11, libXcomposite, libXdamage, libXext, libXfixes,
  libXi, libXrandr, libxcb, libxkbcommon, nspr, nss, pango, pipewire,
  udev, wayland, ... }:

let
  # Some of these are dlopen'd at runtime (xkbcommon-x11, appindicator, pulse, GL).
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
stdenv.mkDerivation rec {
  pname = "wizardchat";
  version = "26.12.10";

  src = fetchurl {
    url = "https://gitlab.com/api/v4/projects/88253244/packages/generic/wizardchat-desktop/v${version}/wizardchat-${version}-linux-x86_64.tar.gz";
    hash = "sha256-otHubO2YHOoTB7Gd2yBnQqhITNb99sslkJBynRZVhgY=";
  };

  nativeBuildInputs = [ autoPatchelfHook wrapGAppsHook3 ];

  autoPatchelfFlags = [ "--preserve-origin" ];

  buildInputs = libs;
  appendRunpaths = map (p: "${lib.getLib p}/lib") libs;

  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/lib $out/share
    install -Dm755 usr/bin/wizardchat-desktop $out/bin/wizardchat-desktop
    cp -a usr/lib/wizardchat $out/lib/
    cp -a usr/share/applications usr/share/icons usr/share/metainfo $out/share/

    runHook postInstall
  '';

  meta = {
    description = "Simple, secure, magical Matrix client";
    homepage = "https://wizardchat.org";
    license = lib.licenses.agpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "wizardchat-desktop";
  };
}
