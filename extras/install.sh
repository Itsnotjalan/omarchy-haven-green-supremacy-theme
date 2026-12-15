#!/bin/bash
# Install or remove the extras, one at a time.
set -euo pipefail
usage() { cat <<'U'
Usage: install.sh <part>            install a part
       install.sh --remove <part>   remove it and put your own files back
       install.sh --check           say what this computer is missing, change nothing

Parts: bar-buttons  window-glow  workspace-slide  lock-screen  dock-icons
U
}
here=$(dirname "$(realpath "$0")")
conf=$HOME/.config/omarchy
data=${XDG_DATA_HOME:-$HOME/.local/share}
state=${XDG_STATE_HOME:-$HOME/.local/state}/haven-green-supremacy
STATS=itsnotjalan.system-stats
LOCK=itsnotjalan.lock
TESTED=4.6.1
CLAUDE_ICON=https://s3-new.macosicons.com/macosicons/parse/Claude__Dark__HrtkF7BbKQ_lowResPng-703bdc35be.png

tmp=
scratch() { tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT; }
die() { echo "Error: $*" >&2; exit 1; }
has() { command -v "$1" >/dev/null 2>&1; }
need() { local c; for c in "$@"; do has "$c" || die "'$c' is missing. Nothing was changed."; done; }

# The dock lists icon files when the set of app launchers changes, so one comes and goes.
reload_icons() {
  local f=$data/applications/zz-icon-reload.desktop
  mkdir -p "$data/applications"
  printf '[Desktop Entry]\nType=Application\nName=Icon reload\nExec=true\n' >"$f"; sleep 2; rm -f "$f"; sleep 2
  omarchy theme set icons >/dev/null 2>&1 || true
  echo "If an icon does not change, log out and back in."
}

check() {
  local c v
  (( EUID != 0 )) && echo "ok       not running as root" || echo "problem  do not run this as root"
  if has omarchy; then
    v=$(omarchy version 2>/dev/null || echo unknown)
    [[ $v == "$TESTED"* ]] && echo "ok       Omarchy $v" || echo "caution  Omarchy $v: only tested on $TESTED"
  else echo "problem  Omarchy not found"; fi
  for c in "hyprctl:window-glow, workspace-slide, lock-screen" "jq:bar-buttons, lock-screen" "python3:bar-buttons" "patch:lock-screen" \
           "curl:dock-icons (Claude Code)" "magick:dock-icons (Claude Code)" "rsvg-convert:dock-icons (GitHub, AFFiNE)" "uv:dock-icons (GitHub, AFFiNE)"; do
    has "${c%%:*}" && echo "ok       ${c%%:*}" || echo "missing  ${c%%:*}, needed by ${c#*:}"
  done
}

# Adds or removes one line at the end of hyprland.lua, then asks Hyprland if it is happy.
HYPR=$HOME/.config/hypr
hypr_add() { # name
  [[ -f $HYPR/hyprland.lua ]] || die "no $HYPR/hyprland.lua. Nothing was changed."
  cp "$here/$1/hgs-$1.lua" "$HYPR/hgs-$1.lua"
  if ! grep -qF "require(\"hypr.hgs-$1\")" "$HYPR/hyprland.lua"; then
    cp -n "$HYPR/hyprland.lua" "$HYPR/hyprland.lua.before-hgs" 2>/dev/null || true
    [[ -z $(tail -c1 "$HYPR/hyprland.lua") ]] || echo >>"$HYPR/hyprland.lua"
    echo "require(\"hypr.hgs-$1\") -- HavenGreenSupremacy" >>"$HYPR/hyprland.lua"
  fi
  hypr_reload || { hypr_drop "$1"; die "Hyprland refused it, so it was taken out again."; }
}
hypr_drop() {
  [[ ! -f $HYPR/hyprland.lua ]] || sed -i "/require(\"hypr\.hgs-$1\")/d" "$HYPR/hyprland.lua"
  rm -f "$HYPR/hgs-$1.lua"; hypr_reload || true
}
hypr_reload() {
  local e; hyprctl reload >/dev/null 2>&1 || true; sleep 1
  e=$(hyprctl configerrors 2>/dev/null || true)
  [[ $e != *hgs-* ]] || { echo "$e" >&2; return 1; }
}
install_hypr() { need omarchy hyprctl; hypr_add "$1"; echo "Installed. It is on already."; }
remove_hypr() { [[ -f $HYPR/hgs-$1.lua ]] || die "not installed."; hypr_drop "$1"; echo "Removed."; }

plugin_put() { # built folder, id
  omarchy plugin validate "$1" >/dev/null || die "Omarchy refused the plugin. Nothing was installed."
  mkdir -p "$conf/plugins"; rm -rf "${conf:?}/plugins/$2"; cp -r "$1" "$conf/plugins/$2"
  omarchy-shell shell rescanPlugins >/dev/null; sleep 1
}
plugin_drop() { # id
  [[ -d $conf/plugins/$1 ]] || die "not installed."
  omarchy plugin disable "$1" || die "could not turn it off, so it was left in place."
  sleep 1; rm -rf "${conf:?}/plugins/$1"; omarchy-shell shell rescanPlugins >/dev/null || true; echo "Removed."
}

install_bar() {
  need omarchy omarchy-shell jq python3
  plugin_put "$here/bar-buttons" "$STATS"
  if ! jq -e --arg i "$STATS" '[.bar.layout[]?[]?.id] | index($i)' "$conf/shell.json" >/dev/null 2>&1; then
    omarchy plugin enable "$STATS" --section right --index 0
  fi
  echo "Installed. The two buttons are on the right side of the bar."
}
remove_bar() { need omarchy omarchy-shell; plugin_drop "$STATS"; }

install_lock() {
  need omarchy omarchy-shell jq patch
  local other; other=$(jq -r '.disabledPlugins // [] | index("omarchy.lock") // empty' "$conf/shell.json" 2>/dev/null || true)
  [[ -z $other || -d $conf/plugins/$LOCK ]] || die "you already use another lock screen. Turn it off first."
  scratch; bash "$here/lock-screen/build.sh" "$tmp/$LOCK" || die "the lock screen was not changed."
  plugin_put "$tmp/$LOCK" "$LOCK"; hypr_add lock-screen
  omarchy plugin enable "$LOCK"
  echo "Installed. Try it now, while you are at the computer: omarchy system lock"
}
remove_lock() { need omarchy omarchy-shell; plugin_drop "$LOCK"; hypr_drop lock-screen; echo "Omarchy's own lock screen is back."; }

place() { # file, path below the icons folder: keeps the user's own file the first time
  local to=$data/icons/hicolor/$2 kept=$state/dock-icons/kept/$2 list=$state/dock-icons/files
  mkdir -p "$(dirname "$to")" "$(dirname "$kept")"; touch "$list"
  if ! grep -qxF "$2" "$list"; then
    if [[ -e $to || -L $to ]]; then cp -P "$to" "$kept"; rm -f "$to"; fi
    echo "$2" >>"$list"
  fi
  cp "$1" "$to"
}
install_dock() {
  need omarchy
  local f; scratch
  place "$here/dock-icons/folio.svg" scalable/apps/folio.svg
  place "$here/dock-icons/omarchy-terminal.svg" scalable/apps/omarchy-terminal.svg
  place "$here/dock-icons/deezer-desktop.svg" scalable/apps/deezer-desktop.svg
  if has uv && has rsvg-convert; then
    rsvg-convert "$here/dock-icons/tile.svg" -o "$tmp/tile.png"; mkdir "$tmp/out"
    uv run --no-project --with numpy --with pillow python "$here/dock-icons/recolor.py" "$tmp/tile.png" "$tmp/out"
    for f in "$tmp"/out/*.png; do [[ ! -e $f ]] || place "$f" "256x256/apps/${f##*/}"; done
  else echo "Skipped GitHub Desktop and AFFiNE: they need uv and rsvg-convert."; fi
  # Someone else's drawing: fetched from its site, not stored here.
  if has curl && has magick && curl -fsSL --max-time 30 -o "$tmp/claude.png" "$CLAUDE_ICON" \
     && magick "$tmp/claude.png" -gravity center -crop 232x232+0+0 +repage -resize 256x256 "PNG32:$tmp/claude-256.png"; then
    place "$tmp/claude-256.png" 256x256/apps/omarchy-agent-claude.png
  else echo "Skipped Claude Code: it needs curl, magick and its download to work."; fi
  echo "Installed."; reload_icons
}
remove_dock() {
  [[ -f $state/dock-icons/files ]] || die "not installed by this script."
  local f; while read -r f; do
    rm -f "$data/icons/hicolor/$f"
    if [[ -e $state/dock-icons/kept/$f || -L $state/dock-icons/kept/$f ]]; then cp -P "$state/dock-icons/kept/$f" "$data/icons/hicolor/$f"; fi
  done <"$state/dock-icons/files"
  rm -rf "$state/dock-icons"; echo "Removed."; reload_icons
}

verb=install
case ${1:-} in
  ''|-h|--help) usage; exit 0 ;;
  --check) check; exit 0 ;;
  --remove) verb=remove; shift ;;
esac
(( EUID != 0 )) || die "do not run this as root."
case ${1:-} in
  bar-buttons) ${verb}_bar ;; window-glow|workspace-slide) ${verb}_hypr "$1" ;;
  lock-screen) ${verb}_lock ;; dock-icons) ${verb}_dock ;;
  *) usage >&2; exit 1 ;;
esac
