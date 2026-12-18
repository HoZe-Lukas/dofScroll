#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Lukas Hois-Zelinka
# scripts/make-portable-all.sh with fake parts: the layout of the package for all systems (three starters at the
# top), the removal of the parts, and a run of the Linux starter with a fake program (unpack once into the cache,
# marker with the data folder of the stick).
# usage: test_portable_all.sh <source dir>
set -eu
trap 'echo "test failed at line $LINENO" >&2' ERR
SRC=${1:?source dir}
T=$(mktemp -d "${TMPDIR:-/tmp}/dofscroll-portable-test.XXXXXX")
trap 'rm -rf "$T"' EXIT
ver=$(sed -n 's/^project(dofscroll VERSION \([0-9][0-9.]*\).*/\1/p' "$SRC/CMakeLists.txt")
d="$T/dist"; mkdir -p "$d" "$T/w/dofscroll-$ver/windows/bin" "$T/l/pkg/usr/bin" "$T/m/dofscroll.app/Contents/MacOS"

# Windows part
: > "$T/w/dofscroll-$ver/dofscroll-windows.exe"
for f in dofscroll.exe dofscroll-ui.exe; do : > "$T/w/dofscroll-$ver/windows/bin/$f"; done
mkdir "$T/w/dofscroll-$ver/windows/bin/devices"; : > "$T/w/dofscroll-$ver/windows/bin/devices/x.conf"
(cd "$T/w" && zip -q -r "$d/dofscroll-$ver-windows-x64-portable-part.zip" "dofscroll-$ver")
# Linux package with a fake interface that reports what it sees
cat > "$T/l/pkg/usr/bin/dofscroll-ui" <<'FAKE'
#!/bin/sh
here=$(cd "$(dirname "$0")" && pwd -P)
echo "ran:$here:$(cat "$here/../dofscroll.portable"):$*"
FAKE
chmod 755 "$T/l/pkg/usr/bin/dofscroll-ui"; : > "$T/l/pkg/usr/bin/dofscroll"
tar czf "$d/dofscroll-$ver-Linux.tar.gz" -C "$T/l" pkg
# macOS part
: > "$T/m/dofscroll.app/Contents/MacOS/dofscroll-ui"
tar czf "$d/dofscroll-$ver-macos-arm64-portable-part.tar.gz" -C "$T/m" dofscroll.app

sh "$SRC/scripts/make-portable-all.sh" "$d" > /dev/null
out="$d/dofscroll-$ver-portable.zip"
[ -s "$out" ]
[ ! -e "$d/dofscroll-$ver-windows-x64-portable-part.zip" ] && [ ! -e "$d/dofscroll-$ver-macos-arm64-portable-part.tar.gz" ]
[ -s "$d/dofscroll-$ver-Linux.tar.gz" ]   # the TGZ is a release file of its own and stays

# layout: exactly three starters at the top, one marker, the shared data folder, one folder per system
list=$(unzip -Z1 "$out")
top="dofscroll-$ver-portable"
for f in dofscroll-windows.exe dofscroll-linux.sh dofscroll-macos.command dofscroll.portable README-portable.txt data/ \
         windows/bin/dofscroll-ui.exe windows/bin/devices/x.conf linux/dofscroll-linux.tar.gz macos/dofscroll-macos.tar.gz; do
    echo "$list" | grep -qx "$top/$f" || { echo "missing in the package: $f" >&2; exit 1; }
done
n=$(echo "$list" | grep -Ec "^$top/[^/]+\.(exe|sh|command)$")
[ "$n" = 3 ]

# the Linux starter: unpacks into the cache once and points the marker at the data folder next to it
mkdir "$T/x" && unzip -q "$out" -d "$T/x"
p="$T/x/$top"
export XDG_CACHE_HOME="$T/cache"
r1=$(sh "$p/dofscroll-linux.sh" --hello)
echo "$r1" | grep -q "^ran:$T/cache/dofscroll-portable/$ver/bin:data=$p/data:--hello$"
: > "$T/cache/dofscroll-portable/$ver/keep"
sh "$p/dofscroll-linux.sh" > /dev/null
[ -e "$T/cache/dofscroll-portable/$ver/keep" ]   # not unpacked again
[ -d "$p/data" ]
echo "test_portable_all ok"
