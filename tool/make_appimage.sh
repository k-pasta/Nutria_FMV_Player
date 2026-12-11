#!/usr/bin/env bash
# Makes an AppImage from a Linux release build: one file that runs without installing
# anything, carrying the libraries not every Linux has (libmpv, FFmpeg, taglib, GTK's
# modules). The same script is in the Player's repository (tool/make_appimage.sh).
#
# usage, from the Flutter project after `flutter build linux --release`:
#   bash tool/make_appimage.sh <version> [output folder, default build/appimage]
#
# It needs Ubuntu 24.04 with the build packages (tool/linux_dev_setup.sh). The tools
# (linuxdeploy, its GTK and AppImage plugins; MIT licensed) are downloaded once into
# ~/.cache/nutria-appimage. An AppImage runs on Linux at least as new as the one it was
# built on (glibc 2.39: Ubuntu 24.04, Debian 13, Fedora 40 and later).
set -euo pipefail

version="${1:?usage: bash tool/make_appimage.sh <version> [output folder]}"
out="$(mkdir -p "${2:-build/appimage}" && cd "${2:-build/appimage}" && pwd)"
name=$(sed -n 's/^set(BINARY_NAME "\(.*\)")$/\1/p' linux/CMakeLists.txt)
id=$(sed -n 's/^set(APPLICATION_ID "\(.*\)")$/\1/p' linux/CMakeLists.txt)
bundle=build/linux/x64/release/bundle
[ -x "$bundle/$name" ] || { echo "No $bundle/$name: run flutter build linux --release first." >&2; exit 1; }

tools="${NUTRIA_APPIMAGE_TOOLS:-$HOME/.cache/nutria-appimage}"
mkdir -p "$tools"
fetch() {
  [ -x "$tools/$2" ] && return
  curl -sSfL -o "$tools/$2" "$1"
  chmod +x "$tools/$2"
}
fetch https://github.com/linuxdeploy/linuxdeploy/releases/download/continuous/linuxdeploy-x86_64.AppImage linuxdeploy-x86_64.AppImage
fetch https://github.com/linuxdeploy/linuxdeploy-plugin-appimage/releases/download/continuous/linuxdeploy-plugin-appimage-x86_64.AppImage linuxdeploy-plugin-appimage-x86_64.AppImage
fetch https://raw.githubusercontent.com/linuxdeploy/linuxdeploy-plugin-gtk/master/linuxdeploy-plugin-gtk.sh linuxdeploy-plugin-gtk.sh
export PATH="$tools:$PATH"
# The tools are AppImages themselves; this runs them without FUSE (WSL, GitHub's runners).
export APPIMAGE_EXTRACT_AND_RUN=1

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
appdir="$work/AppDir"
# Flutter's bundle keeps its layout (lib/ and data/ next to the program), which it needs.
mkdir -p "$appdir/usr/bin"
cp -r "$bundle"/. "$appdir/usr/bin/"

# The launcher: the bundled libraries first, then the hooks plugins add (GTK's settings).
# media_kit opens libmpv itself, trying libmpv.so first: where the system has one (from
# libmpv-dev), that would be a second libmpv beside the bundled one the video plugin
# links, and a player made by one copy aborts in the other. So it gets the bundled path.
cat > "$work/AppRun" <<EOF
#!/bin/sh
here="\$(dirname "\$(readlink -f "\$0")")"
export LD_LIBRARY_PATH="\$here/usr/bin/lib:\$here/usr/lib\${LD_LIBRARY_PATH:+:\$LD_LIBRARY_PATH}"
export LIBMPV_LIBRARY_PATH="\$here/usr/lib/libmpv.so.2"
for hook in "\$here"/apprun-hooks/*.sh; do
  [ -f "\$hook" ] && . "\$hook"
done
exec "\$here/usr/bin/$name" "\$@"
EOF
chmod +x "$work/AppRun"

# libmpv links JACK's library, which linuxdeploy leaves to the system like sound and
# graphics; but Ubuntu's desktop doesn't have it (Fedora's does), and without it no
# video could play. JACK itself is only used if a JACK server is running.
jack=$(ldconfig -p | awk '/libjack\.so\.0 /{print $NF; exit}')
[ -n "$jack" ] || { echo "libjack.so.0 not found: install libjack-jackd2-0." >&2; exit 1; }

export DEPLOY_GTK_VERSION=3
export LINUXDEPLOY_OUTPUT_VERSION="$version"
export LDAI_OUTPUT="$out/$name-$version-x86_64.AppImage"
linuxdeploy-x86_64.AppImage \
  --appdir "$appdir" \
  --executable "$appdir/usr/bin/$name" \
  --deploy-deps-only "$appdir/usr/bin/lib" \
  --library "$jack" \
  --desktop-file "linux/packaging/$id.desktop" \
  --icon-file "linux/packaging/$id.png" \
  --custom-apprun "$work/AppRun" \
  --plugin gtk \
  --output appimage

echo "Made $LDAI_OUTPUT ($(du -h "$LDAI_OUTPUT" | cut -f1))"
