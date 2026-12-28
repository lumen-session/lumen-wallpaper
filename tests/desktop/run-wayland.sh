#!/bin/bash
# lumen-wallpaper in a Wayland session of its own, with two monitors that are not there (headless).
#
#   tests/desktop/run-wayland.sh [PREFIX]
#
# Needs a lumen-wm with its Wayland backend (LUMEN_WM=its path), wlr-randr, swaybg, grim and convert.
set -u
PREFIX=${1:-/usr/local}
WM=${LUMEN_WM:-$PREFIX/bin/lumen-wm}
for tool in wlr-randr swaybg grim; do
    command -v $tool >/dev/null || { echo "skipped: there is no $tool"; exit 0; }
done
ldd "$WM" 2>/dev/null | grep -q wlroots || { echo "skipped: $WM has no Wayland backend"; exit 0; }
WORK=$(mktemp -d) || exit 1
mkdir -m700 "$WORK/run"
export HOME=$WORK/home PATH=$WORK/bin:$PREFIX/bin:$PATH XDG_RUNTIME_DIR=$WORK/run LC_ALL=C.UTF-8 LANGUAGE=es
export XDG_CONFIG_HOME=$HOME/.config XDG_DATA_HOME=$HOME/.local/share XDG_STATE_HOME=$HOME/.local/state \
       XDG_CACHE_HOME=$HOME/.cache LUMEN_BACKEND=wayland XDG_SESSION_TYPE=wayland
export DBUS_SESSION_BUS_ADDRESS=unix:path=/nonexistent
unset DISPLAY WAYLAND_DISPLAY
wm=
trap 'kill $wm 2>/dev/null; wait 2>/dev/null; rm -rf "$WORK"' EXIT       # swaybg ends with its compositor
mkdir -p "$WORK/bin" "$XDG_CONFIG_HOME/lumen" "$XDG_STATE_HOME"
for tool in nitrogen xrandr xdotool; do
    printf '#!/bin/sh\necho %s >>"%s/x11"\n' $tool "$WORK" >"$WORK/bin/$tool"
done
printf '#!/bin/sh\n' >"$WORK/bin/notify-send"
chmod +x "$WORK"/bin/*
n=0 fails=0
ok() { n=$((n + 1)); if [ "$1" = 0 ]; then echo "ok $n - $2"; else fails=$((fails + 1)); echo "not ok $n - $2"; fi; }
start() {
    env WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_HEADLESS_OUTPUTS=2 \
        ${LUMEN_WM_LIBS:+LD_LIBRARY_PATH=$LUMEN_WM_LIBS} "$WM" --sm-disable >"$WORK/wm.log" 2>&1 & wm=$!
    for i in $(seq 100); do [ -S "$WORK/run/wayland-0" ] && break; read -rt 0.1 <> <(:); done
    export WAYLAND_DISPLAY=wayland-0
    sleep 0.5
    wlr-randr --output HEADLESS-1 --pos 0,0 --output HEADLESS-2 --pos 1280,0
}
# the middle of each screen
colours() { grim "$WORK/a.png" && convert "$WORK/a.png" -format '%[hex:p{900,300}] %[hex:p{2200,300}]' info:; }
for c in red green blue; do convert -size 64x36 xc:$c "$WORK/$c.png"; done

start
[ -S "$WORK/run/wayland-0" ] || { echo "Bail out! lumen-wm did not start on Wayland"; cat "$WORK/wm.log"; exit 1; }
lumen-wallpaper "$WORK/red.png" && [ "$(colours)" = "FF0000 FF0000" ]
ok $? "the wallpaper goes to every monitor"
lumen-wallpaper "$WORK/blue.png" && [ "$(colours)" = "0000FF 0000FF" ]
ok $? "and another takes its place"
if [ -n "${POINTER:-}" ]; then      # a program that puts the pointer on the second monitor
    $POINTER; lumen-wallpaper --here "$WORK/red.png" && [ "$(colours)" = "0000FF FF0000" ]
    ok $? "or only to the one with the pointer"
fi
now=$(colours)
! lumen-wallpaper "$WORK/none.jpg" 2>"$WORK/err" && grep -q 'No existe la imagen' "$WORK/err" && [ "$(colours)" = "$now" ]
ok $? "a picture that isn't there is an error"
kill $wm; wait $wm; start
[ "$(colours)" != "$now" ] && lumen-wallpaper --restore && [ "$(colours)" = "$now" ]
ok $? "the next session shows it again"
# one picture across both, and two that change it at once
kept=$XDG_DATA_HOME/lumen-wm/wallpapers; mkdir -p "$kept"
for c in red green blue; do convert -size 640x90 xc:$c "$kept/$c.png"; done
python3 -B - "$PREFIX" <<'PY'
import sys
sys.path.insert(0, sys.argv[1] + "/share/lumen-wm")
import lumen_wallpapers as w
sys.exit(w.spread(w.KEPT + "/red.png", w.SESSION.outputs()))
PY
[ "$(colours)" = "FF0000 FF0000" ]; ok $? "one goes across them"
lumen-wallpaper --next & sleep 0.3; lumen-wallpaper --next; wait $!
now=$(colours); [ "$now" != "303030 303030" ] && [ "${now% *}" = "${now#* }" ] && [ "$(ls "$XDG_DATA_HOME"/lumen-wm/span-wayland/*.png | wc -l)" = 2 ]
ok $? "two that change it at once leave a wallpaper ($now)"
[ ! -e "$WORK/x11" ] && [ ! -e "$XDG_CONFIG_HOME/nitrogen" ]
ok $? "nothing of X11's was used"
echo "1..$n"
[ "$fails" = 0 ]
