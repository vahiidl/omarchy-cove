#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
HOME=$(mktemp -d /tmp/cove-dock.XXXXXX)
export HOME
cleanup() {
    for proc in "${pid:-}" "${mousepid:-}" "${swaypid:-}"; do
        if [[ -n "$proc" ]]; then kill "$proc" 2>/dev/null || true; fi
    done
    rm -rf -- "$HOME"
}
trap cleanup EXIT
export XDG_RUNTIME_DIR="$HOME/run" XDG_DATA_HOME="$HOME/.local/share" XDG_CONFIG_HOME="$HOME/.config" XDG_STATE_HOME="$HOME/.local/state" XDG_CACHE_HOME="$HOME/.cache"
unset WAYLAND_DISPLAY DISPLAY HYPRLAND_INSTANCE_SIGNATURE HYPRLAND_CMD SWAYSOCK I3SOCK DBUS_SESSION_BUS_ADDRESS
export DBUS_SYSTEM_BUS_ADDRESS=unix:path="$HOME/nobus"
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 WLR_HEADLESS_OUTPUTS=1 WLR_HEADLESS_POINTERS=1 QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software QT_QPA_PLATFORMTHEME= QT_STYLE_OVERRIDE=
if [[ ${1:-} == --multi ]]; then export WLR_HEADLESS_OUTPUTS=2; fi
mkdir -m 700 -p "$XDG_RUNTIME_DIR" "$XDG_DATA_HOME/applications" "$HOME/bin" "$HOME/lab/Commons" "$XDG_CONFIG_HOME/omarchy" "$XDG_STATE_HOME/omarchy/cove"
export PATH="$HOME/bin:$PATH"
printf '#!/bin/sh\necho "[]"\n' > "$HOME/bin/hyprctl"
printf '#!/bin/sh\nexit 1\n' > "$HOME/bin/omarchy-shell"
cp "$HOME/bin/omarchy-shell" "$HOME/bin/omarchy"
echo '["folio","omacalc","omawrite","zen-browser"]' > "$HOME/pins"
cat > "$HOME/bin/omarchy-dock" <<'STUB'
#!/bin/bash
set -eu
[[ $1 == pinned ]]
shift
echo "$*" >> "$HOME/commands"
jq -cn --args '$ARGS.positional' "$@" > "$HOME/new"
mv "$HOME/new" "$HOME/pins"
STUB
chmod +x "$HOME/bin/"*
printf 'xwayland disable\noutput * mode 1024x768\nseat seat0 cursor set 0 0\n' > "$HOME/sway.conf"
if [[ ${1:-} == --actions ]]; then
    echo 'for_window [title="^(Test actions|Cove System Settings)$"] floating enable, border none' >> "$HOME/sway.conf"
fi
if [[ ${1:-} == --welcome ]]; then echo 'for_window [title="^Cove Setup$"] floating enable, border none' >> "$HOME/sway.conf"; fi
sway -c "$HOME/sway.conf" > "$HOME/sway.log" 2>&1 &
swaypid=$!
for i in {1..60}; do [[ -S $HOME/run/wayland-1 ]] && break; sleep .05; done
export SWAYSOCK="$HOME/run/sway-ipc.$UID.$swaypid.sock"
export WAYLAND_DISPLAY=wayland-1
test -S "$SWAYSOCK"
test -S "$HOME/run/wayland-1"
ln -s /usr/share/omarchy/shell/Commons/WatchedFile.qml "$HOME/lab/Commons/"
cat > "$HOME/lab/Commons/Style.qml" <<'QML'
pragma Singleton
import QtQuick
QtObject { function duration(ms) { return ms } }
QML
for name in folio omacalc omawrite zen-browser; do
cat > "$XDG_DATA_HOME/applications/$name.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=$name
Icon=$name
Exec=$HOME/bin/stub
DESKTOP
done
printf '#!/bin/sh\ntouch "$HOME/launched"\n' > "$HOME/bin/stub"
chmod +x "$HOME/bin/"*
cp FileStack.qml Dock.qml DockOrder.qml Motion.qml "$HOME/lab/"
cp -r ui icons assets "$HOME/lab/"
if [[ ${COVE_TEST_NATIVE:-0} == 1 ]]; then
    cp dist/native/vahid.cove/cove-native "$HOME/lab/"
    cp dist/native/vahid.cove/ui/Backend.js "$HOME/lab/ui/"
fi
if [[ ${1:-} == --showcase ]]; then shift; source tests/showcase.sh; fi
if [[ ${1:-} == --welcome ]]; then shift; source tests/welcome-smoke.sh; fi
if [[ ${1:-} == --bench ]]; then shift; source tests/bench.sh; fi
if [[ ${1:-} == --bar ]]; then shift; source tests/bar-smoke.sh; fi
if [[ ${1:-} == --privacy ]]; then shift; source tests/privacy-smoke.sh; fi
if [[ ${1:-} == --mixer ]]; then shift; source tests/mixer-smoke.sh; fi
if [[ ${1:-} == --lock ]]; then shift; source tests/lock-smoke.sh; fi
if [[ ${1:-} == --icons ]]; then shift; source tests/icons-smoke.sh; fi
if [[ ${1:-} == --multi ]]; then shift; source tests/multi-smoke.sh; fi
if [[ ${1:-} == --actions ]]; then shift; source tests/action-smoke.sh; fi
if [[ ${1:-} == --launcher ]]; then shift; source tests/launcher-smoke.sh; fi
if [[ ${1:-} == --overview ]]; then shift; source tests/overview-smoke.sh; fi
if [[ ${1:-} == --context ]]; then shift; source tests/context-smoke.sh; fi
if [[ ${1:-} == --windows ]]; then shift; source tests/windows-smoke.sh; fi
if [[ ${1:-} == --menu ]]; then shift; source tests/menu-smoke.sh; fi
if [[ ${1:-} == --service ]]; then
    shift
    source tests/service-smoke.sh
fi
cat > "$HOME/lab/shell.qml" <<'QML'
import QtQuick
import Quickshell
import qs.Commons
ShellRoot {
    id: test
    property bool locked: false
    property alias arrangement: arrangement
    WatchedFile { id: stored; path: Quickshell.env("HOME")+"/pins" }
    DockOrder { id: arrangement; home: Quickshell.env("HOME"); pins: JSON.parse(stored.text) }
    property var history: []
    property var defaults: ({})
    function coveIcon(icon,id) { return Qt.resolvedUrl("icons/"+icon+".svg").toString() }
    function toggleApps() { console.log("LAUNCHED") }
    Variants {
        model: Quickshell.screens
        Dock {
            host: test
            config: ({position:"bottom",visibility:"always",pinned:arrangement.pins})
            options: ({dockSize:0.44,dockFiles:false})
            onHeightChanged: console.log("DEPTH",height)
            onContextIdChanged: console.log("MENU",contextId)
            onItemsChanged: console.log("ITEMS",items.map(item=>item.id).join(","))
        }
    }
}
QML
mkfifo "$HOME/run/actions"; exec 3<>"$HOME/run/actions"
python3 -B tests/dock-pointer.py &
mousepid=$!
start_dock() {
    quickshell -p "$HOME/lab" --no-color >>"$HOME/log" 2>&1 &
    pid=$!
    sleep 1
    kill -0 "$pid" || { cat "$HOME/log"; exit 1; }
}
start_dock
pointer() { echo "$*" >&3; sleep .22; }
pointer set 457 728
grim -c "$HOME/before.png"
pointer press button3
pointer release button3
sleep .6
[[ $(grep 'MENU' "$HOME/log"|tail -1) == *"MENU folio" ]]
grim -c "$HOME/menu.png"
pointer set 450 651
[[ $(grep 'MENU' "$HOME/log"|tail -1) == *"MENU folio" ]]
pointer set 457 728
pointer press button3
pointer release button3
pointer set 402 728
pointer press button3
pointer release button3
[[ $(grep 'MENU' "$HOME/log"|tail -1) == *"MENU cove-launchpad" ]]
pointer press button3
pointer release button3
pointer set 457 728
pointer press button1
pointer set 567 728
grim -c "$HOME/drag.png"
pointer release button1
sleep .5
grim -c "$HOME/after.png"
[[ ! -e "$HOME/launched" ]]
[[ $(cat "$HOME/commands") == 'omacalc omawrite folio zen-browser' ]]
# Drop Apps after Calculator. No synthetic desktop ID should be saved.
pointer set 402 728
pointer press button1
pointer set 457 728
pointer release button1
[[ $(cat "$XDG_STATE_HOME/omarchy/cove/apps-position") == 1 ]]
grep -q 'MENU folio' "$HOME/log"
[[ $(sed -n '/MENU folio/,$p' "$HOME/log" | grep -c 'DEPTH' || true) == 0 ]]
kill "$pid"
wait "$pid" || true
start_dock
grep 'ITEMS' "$HOME/log" | tail -1 | grep -q 'omacalc,cove-launchpad,omawrite,folio,zen-browser'
# Pull Calculator out, verify it disappears, then Undo before expiry.
pointer set 396 728
pointer press button1
pointer set 396 592
pointer release button1
sleep .35
[[ $(tail -1 "$HOME/commands") == 'omawrite folio zen-browser' ]] || { cat "$HOME/commands"; exit 1; }
pointer set 512 655
pointer press button1
pointer release button1
sleep .35
[[ $(tail -1 "$HOME/commands") == 'omacalc omawrite folio zen-browser' ]] || { cat "$HOME/commands"; exit 1; }
if grep -E 'WARN scene:|LAUNCHED|TypeError|ReferenceError' "$HOME/log"; then exit 1; fi
if [[ ${1:-} == --capture ]]; then
    mkdir -p docs/captures
    magick montage "$HOME"/{before,menu,drag,after}.png -crop 480x210+272+558 -tile 2x2 -geometry +2+2 docs/captures/dock-interactions.png
fi
echo "Dock menu geometry, pointer drag and restart order passed"
