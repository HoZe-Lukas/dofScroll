#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Lukas Hois-Zelinka
#
# The portable package for all systems: one folder for a USB stick with the three starters at the top
# (dofscroll-windows.exe, dofscroll-linux.sh, dofscroll-macos.command), one shared data/ folder and one
# folder per system. Assembled from the parts of the build jobs in <dist-dir> (the release job):
#
#   dofscroll-<v>-windows-x64-portable-part.zip   dofscroll-windows.exe and windows/bin/ (installers.yml)
#   dofscroll-<v>-Linux.tar.gz                    the TGZ package (linux-packages.yml)
#   dofscroll-<v>-macos-arm64-portable-part.tar.gz  dofscroll.app (build-dmg.sh)
#
# and writes dofscroll-<v>-portable.zip; the two parts are removed (they are no release files). Linux and
# macOS stay archives inside the folder: a USB stick formatted exFAT or FAT32 cannot hold symbolic links or
# program flags, so the starters unpack the program into the user's cache and run it from there (src/platform/
# portable.hpp: the marker names the data folder on the stick).
#
#   make-portable-all.sh <dist-dir>
set -eu

dist="${1:?directory with the parts}"
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/.." && pwd)
version=$(sed -n 's/^project(dofscroll VERSION \([0-9][0-9.]*\).*/\1/p' "$root/CMakeLists.txt")
[ -n "$version" ] || { echo "make-portable-all: no project version" >&2; exit 1; }

winpart="$dist/dofscroll-$version-windows-x64-portable-part.zip"
tgz="$dist/dofscroll-$version-Linux.tar.gz"
macpart="$dist/dofscroll-$version-macos-arm64-portable-part.tar.gz"
for f in "$winpart" "$tgz" "$macpart"; do
    [ -s "$f" ] || { echo "make-portable-all: missing $f" >&2; exit 1; }
done

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT INT TERM
name="dofscroll-$version-portable"
dest="$work/$name"
mkdir -p "$dest/data" "$dest/linux" "$dest/macos"

# Windows: the part holds dofscroll-windows.exe and windows/ (checked: exactly one program at the top)
mkdir "$work/win"
unzip -q "$winpart" -d "$work/win"
cp -R "$work/win"/*/. "$dest/"
[ -f "$dest/dofscroll-windows.exe" ] && [ -f "$dest/windows/bin/dofscroll-ui.exe" ] && [ -f "$dest/windows/bin/dofscroll.exe" ] ||
    { echo "make-portable-all: the Windows part lacks dofscroll-windows.exe or windows/bin/" >&2; exit 1; }

# Linux and macOS: the archives themselves, plus the version the starters unpack into the cache
cp "$tgz" "$dest/linux/dofscroll-linux.tar.gz"
cp "$macpart" "$dest/macos/dofscroll-macos.tar.gz"
printf '%s\n' "$version" > "$dest/linux/VERSION"
printf '%s\n' "$version" > "$dest/macos/VERSION"
tar tzf "$dest/macos/dofscroll-macos.tar.gz" | grep -q '^dofscroll.app/Contents/MacOS/dofscroll-ui$' ||
    { echo "make-portable-all: the macOS part has no dofscroll.app" >&2; exit 1; }
tar tzf "$tgz" | grep -q '/usr/bin/dofscroll-ui$' ||
    { echo "make-portable-all: the TGZ package has no usr/bin/dofscroll-ui" >&2; exit 1; }

cat > "$dest/dofscroll-linux.sh" <<'LAUNCHER'
#!/bin/sh
# dofscroll, portable, Linux: unpacks the program into the cache of the user (once per version) and starts it
# with the settings in the folder data next to this file. Needs spacenavd on the system.
set -eu
here=$(cd "$(dirname "$0")" && pwd -P)
ver=$(cat "$here/linux/VERSION")
cache="${XDG_CACHE_HOME:-$HOME/.cache}/dofscroll-portable"
dir="$cache/$ver"
mkdir -p "$here/data" || { echo "dofscroll: cannot write to $here/data (read-only drive?)" >&2; exit 1; }
if [ ! -f "$dir/.complete" ]; then
    rm -rf "$cache"
    mkdir -p "$cache/unpack"
    tar xzf "$here/linux/dofscroll-linux.tar.gz" -C "$cache/unpack"
    usr=$(find "$cache/unpack" -type d -name usr -prune | head -n 1)
    [ -x "$usr/bin/dofscroll-ui" ] || { echo "dofscroll: the package is damaged" >&2; exit 1; }
    mv "$usr" "$dir"
    rm -rf "$cache/unpack"
    touch "$dir/.complete"
fi
printf 'data=%s\n' "$here/data" > "$dir/dofscroll.portable"
exec "$dir/bin/dofscroll-ui" "$@"
LAUNCHER
cat > "$dest/dofscroll-macos.command" <<'LAUNCHER'
#!/bin/sh
# dofscroll, portable, macOS: unpacks the app into the cache of the user (once per version, without the
# quarantine mark) and opens it with the settings in the folder data next to this file.
set -eu
here=$(cd "$(dirname "$0")" && pwd -P)
ver=$(cat "$here/macos/VERSION")
cache="$HOME/Library/Caches/dofscroll-portable"
dir="$cache/$ver"
mkdir -p "$here/data" || { echo "dofscroll: cannot write to $here/data (read-only drive?)"; exit 1; }
if [ ! -f "$dir/.complete" ]; then
    rm -rf "$cache"
    mkdir -p "$dir"
    tar xzf "$here/macos/dofscroll-macos.tar.gz" -C "$dir"
    xattr -dr com.apple.quarantine "$dir" 2>/dev/null || true
    touch "$dir/.complete"
fi
printf 'data=%s\n' "$here/data" > "$dir/dofscroll.portable"
open "$dir/dofscroll.app"
LAUNCHER
chmod 755 "$dest/dofscroll-linux.sh" "$dest/dofscroll-macos.command"
printf '%s\n' 'This file makes the folder portable: dofscroll keeps its settings in the folder data next to it.' > "$dest/dofscroll.portable"

cp "$root/LICENSE" "$root/THIRD-PARTY-NOTICES.md" "$dest/"
cat > "$dest/README-portable.txt" <<README
dofscroll $version, portable for Windows, Linux and macOS

Copy this whole folder to a USB stick (exFAT works on all three systems) or anywhere else, then start the file for
your system:

  Windows   dofscroll-windows.exe       (SmartScreen: More info > Run anyway; the program is not signed)
  Linux     dofscroll-linux.sh          (or: sh dofscroll-linux.sh; needs spacenavd running)
  macOS     dofscroll-macos.command     (right-click > Open the first time; the app is not notarized)

Your settings, profiles and logs are in the folder data next to the starters, the same folder for all three systems.
Copy data to back up or move them. Nothing is written to %APPDATA%, ~/.config or ~/Library. Start at login is not
offered. Quit the program (tray or menu bar icon > Quit) before you remove the drive.

Windows runs from the folder (windows/bin). Linux and macOS unpack their program once into your cache folder
(~/.cache/dofscroll-portable, ~/Library/Caches/dofscroll-portable) and run from there, because an exFAT or FAT drive
cannot hold the links and flags the programs need; a new version of this folder replaces the cached copy. On macOS the
two permissions (Input Monitoring and Accessibility) are asked for the app in that cache folder, once.

One settings folder for three systems: the settings files are the same format on all of them, but the axis directions
of the official driver differ between the systems (docs/configuration.md); check the motions after the first start on
another system. The first start on each system uses the example settings for that system only when data is still empty.
Details: docs/installation.md, section 6. Licenses: LICENSE, THIRD-PARTY-NOTICES.md.
README

out="$dist/$name.zip"
rm -f "$out"
(cd "$work" && zip -q -r -y -X "$out" "$name")
rm -f "$winpart" "$macpart"
echo "make-portable-all: $out"
