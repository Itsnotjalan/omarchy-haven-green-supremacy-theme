#!/bin/bash
# Build the lock screen from the one in the Omarchy installed on this computer.
# Usage: build.sh <plugin-folder>
# It stops if the patch does not fit exactly: a lock screen is no place to guess.
set -euo pipefail
here=$(dirname "$(realpath "$0")"); src=/usr/share/omarchy/shell/plugins/lock; out=${1:?usage: build.sh <plugin-folder>}
[[ ! -e $out ]] || { echo "$out already exists" >&2; exit 1; }
mkdir -p "$out"; cp -rL "$src/." "$out/"; chmod -R u+w "$out"
if ! patch -d "$out" -p1 --fuzz=0 --no-backup-if-mismatch -s <"$here/lock.patch"; then
  rm -rf "$out"; echo "This Omarchy version has a different lock screen. Nothing was installed." >&2; exit 1
fi
cp "$here"/{Storm,PixelClock,Hours,Dawn}.qml "$here"/sky.frag{,.qsb} "$out/"
jq '.id = "itsnotjalan.lock" | .name = "Storm Lock Screen" | .omarchy = ((.omarchy // {}) + {clonedFrom: "omarchy.lock"}) | del(.omarchy.clonePaths)' \
  "$src/manifest.json" >"$out/manifest.json"
