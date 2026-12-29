#!/bin/bash
# Real Hyprland focus handling nested in headless Sway. No user bus or display.
set -Eeuo pipefail
if [[ ${1:-} != clean ]]; then
    exec env -i USER="$USER" LOGNAME="$USER" PATH=/usr/bin LANG=C.UTF-8 bash "$0" clean "$@"
fi
unset WAYLAND_DISPLAY DISPLAY HYPRLAND_INSTANCE_SIGNATURE HYPRLAND_CMD SWAYSOCK I3SOCK
project=$(cd "$(dirname "$0")/.." && pwd)
HOME=$(mktemp -d /tmp/cove-dock.XXXXXX)
export HOME
export XDG_RUNTIME_DIR="$HOME/run" XDG_DATA_HOME="$HOME/.local/share" XDG_CONFIG_HOME="$HOME/.config" XDG_STATE_HOME="$HOME/.local/state" XDG_CACHE_HOME="$HOME/.cache"
export DBUS_SYSTEM_BUS_ADDRESS=unix:path="$HOME/nobus" DBUS_SESSION_BUS_ADDRESS=unix:path="$HOME/nobus"
mkdir -m 700 -p "$HOME/run" "$HOME/bin" "$HOME/lab/Commons" "$XDG_DATA_HOME/applications"
cd "$HOME"
export PATH="$HOME/bin:/usr/bin"
for c in omarchy omarchy-shell omarchy-dock hyprctl xdg-user-dir xdg-open gio systemctl dbus-update-activation-environment; do printf '#!/bin/sh\nexit 1\n' >"bin/$c"; done
chmod +x bin/*
echo "Private lab $HOME"
clean() {
    for proc in "${pid:-}" "${windowpid:-}" "${secondpid:-}" "${mousepid:-}" "${hypid:-}" "${relay:-}" "${swaypid:-}"; do
        if [[ -n $proc ]]; then
            kill "$proc" 2>/dev/null || true
            # Keep the parent display alive until its child finishes teardown.
            if [[ "$proc" == "${hypid:-}" ]]; then wait "$proc" || true; fi
        fi
    done
    wait || true
    if [[ "$HOME" == /tmp/cove-dock.* ]]; then rm -rf -- "$HOME"; fi
}
trap clean EXIT
ulimit -c 0
nodes=(/dev/dri/renderD*)
test -r "${nodes[0]}" || { echo 'A render node is required for nested Hyprland.'; exit 1; }
printf 'xwayland disable\noutput * mode 1024x768\ndefault_border none\nseat seat0 cursor set 0 0\n' > sway.conf
WLR_BACKENDS=headless WLR_RENDERER=gles2 WLR_RENDER_DRM_DEVICE="${nodes[0]}" WLR_LIBINPUT_NO_DEVICES=1 WLR_HEADLESS_OUTPUTS=1 WLR_HEADLESS_POINTERS=1 sway --unsupported-gpu -c "$HOME/sway.conf" >sway.log 2>&1 &
swaypid=$!
for i in {1..70}; do [[ -S run/wayland-1 ]] && break; sleep .05; done
test -S run/wayland-1 || { tail -18 sway.log; exit 1; }
export WAYLAND_DISPLAY=wayland-1
cat > config.lua <<'LUA'
hl.monitor({output="",mode="preferred",position="auto",scale=1})
hl.config({general={gaps_in=0,gaps_out=0,border_size=0},animations={enabled=false},misc={disable_hyprland_logo=true,disable_splash_rendering=true},xwayland={enabled=false}})
hl.config({decoration={blur={enabled=true,size=4,passes=2,xray=false}}})
LUA
(cd "$project"; python3 -B -c 'import cove; print(cove.GLASS_RULE)') >> config.lua
if [[ ${2:-} == --switch ]]; then
    echo 'package.path = "/usr/share/omarchy/?.lua;" .. package.path' >>config.lua
    echo 'require("default.hypr.helpers")' >>config.lua
    cat "$project/switcher.lua" >>config.lua
fi
python3 -B "$project/tests/nested-output.py" >parent.log 2>&1 & relay=$!
for i in {1..20}; do [[ -S run/parent ]] && break; sleep .04; done
test -S run/parent
WAYLAND_DISPLAY=parent AQ_DRM_DEVICES=/dev/null HYPRLAND_NO_SD_NOTIFY=1 HYPRLAND_NO_SD_VARS=1 Hyprland -c "$HOME/config.lua" >hypr.log 2>&1 &
hypid=$!
for i in {1..100}; do [[ -S run/wayland-2 ]] && break; sleep .05; done
sleep .5
if ! kill -0 "$hypid" || [[ ! -S run/wayland-2 ]]; then tail -6 hypr.log; tail -7 run/hypr/*/hyprland.log; tail -3 parent.log; tail -10 sway.log; exit 1; fi
echo 'nested Hyprland active'
cp "$project"/{Dock.qml,DockOrder.qml,FileStack.qml,Motion.qml} lab/
cp -r "$project"/{ui,icons,assets} lab/
ln -s /usr/share/omarchy/shell/Commons/WatchedFile.qml lab/Commons/
cat >lab/Commons/Style.qml <<'QML'
pragma Singleton
import QtQuick
QtObject { function duration(ms) { return ms } }
QML
for name in folio omacalc omawrite zen-browser; do
printf '[Desktop Entry]\nType=Application\nName=%s\nIcon=%s\nExec=/usr/bin/true\n' "$name" "$name" > "$XDG_DATA_HOME/applications/$name.desktop"
done
cat >lab/shell.qml <<'QML'
import QtQuick
import Quickshell
import Quickshell.Io
ShellRoot {
    id: test
    property bool locked: false
    property string edge: "bottom"
    function activate(targets) { console.log("PREVIEW FOCUS",targets[0].address) }
    function moveWindow(client,id) { console.log("PREVIEW MOVE",client.address,id) }
    IpcHandler {
        target: "lab"
        function side(value: string): void { test.edge=value }
    }
    property alias arrangement: arrangement
    property var history: []
    property var defaults: ({})
    DockOrder { id: arrangement; home: Quickshell.env("HOME"); pins: ["folio","omacalc","omawrite"] }
    function coveIcon(icon,id) {
        const name = arrangement.pins.includes(icon) ? icon : "zen-browser"
        return Qt.resolvedUrl("icons/"+name+".svg").toString()
    }
    Dock {
        host:test; modelData:Quickshell.screens[0]
        readonly property bool windowReady: items.some(r=>r.id==="zen-browser" && r.windows.length>0)
        onWindowReadyChanged: if (windowReady) console.log("WINDOW READY")
        onClientsChanged: console.log("WINDOWS", clients.length)
        config: ({position:test.edge,visibility:test.edge==="bottom"?"always":"hidden",pinned:arrangement.pins})
        options: ({dockSize:0,magnification:.13,dockFiles:true})
        onContextIdChanged: console.log("MENU",Date.now(),contextId||"closed")
        onMenuArmedChanged: console.log("ARM",Date.now(),menuArmed)
        onWorkspaceChanged: console.log("WORKSPACE",workspace)
        onUseFocusGrabChanged: console.log("GRAB",useFocusGrab)
        Component.onCompleted: console.log("PANEL",screen.width,screen.height,useFocusGrab)
    }
}
QML
mkdir -p "$XDG_DATA_HOME/Trash/files"
mkfifo run/actions; exec 3<>run/actions
python3 -B "$project/tests/dock-pointer.py" &
mousepid=$!
instance=$(basename "$HOME"/run/hypr/*)
test -S "$HOME/run/hypr/$instance/.socket.sock"
export QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software
pointer() { echo "$*" >&3; sleep .13; }
right() { pointer set "$1" 733; pointer press button3; pointer release button3; }
# Keep the client socket path below Qt's Unix-domain socket name limit.
ln -s run r
if [[ ${2:-} == --switch ]]; then
    source "$project/tests/switch-smoke.sh"
    exit 0
fi
source "$project/tests/glass-smoke.sh"
WAYLAND_DISPLAY=wayland-2 foot --app-id=zen-browser /usr/bin/sleep 45 >foot.log 2>&1 &
windowpid=$!
sleep .35
kill -0 "$windowpid" || { tail foot.log; exit 1; }
XDG_RUNTIME_DIR="$HOME/r" WAYLAND_DISPLAY=wayland-2 HYPRLAND_INSTANCE_SIGNATURE="$instance" quickshell -p "$HOME/lab" --no-color >lab.log 2>&1 &
pid=$!
trap 'echo "Dock check failed on line $LINENO for $BASH_COMMAND"; tail -25 lab.log' ERR
for i in {1..70}; do grep -q 'WORKSPACE 1' lab.log && break; sleep .05; done
grep -q 'PANEL 1024 768 true' lab.log
for i in {1..70}; do grep -q 'WINDOW READY' lab.log && break; sleep .05; done
grep -q 'WINDOW READY' lab.log
sleep .35
expect_event() {
    for attempt in {1..18}; do
        if [[ $(grep "qml: $1 " lab.log | tail -1) == *" $2" ]]; then return 0; fi
        sleep .03
    done
    echo "Expected $1 $2"
    return 1
}
menu() { expect_event MENU "$1"; }
armed() { expect_event ARM true; }
key() { WAYLAND_DISPLAY=wayland-2 wtype -s 100 "$@"; sleep .2; }
# The thumbnail is backed by the isolated foot window. Record the resolved
# address without actually moving or closing it during the menu checks.
pointer set 548 733
sleep .35
pointer set 548 697
pointer set 548 618
pointer press button1
pointer release button1
grep -q 'PREVIEW FOCUS' lab.log
pointer set 548 733
sleep .35
pointer set 548 697
pointer set 548 618
pointer press button1
pointer set 615 618
pointer release button1
address=$(awk '/PREVIEW FOCUS/ {print $NF}' lab.log | tail -1)
grep -q "PREVIEW MOVE $address 2" lab.log
echo "Preview click and drag resolved the same window and Desktop 2."
# Check the grab itself. In 0.18.0, hover sometimes kept an inert menu visible.
for attempt in 1 2 3; do
    right 427
    menu folio
    armed
    pointer set 427 660
    menu folio
    armed
    pointer set 801 441
    pointer press button1; pointer release button1
    menu closed
    pointer set 548 733
    sleep .25
    right 548
    menu zen-browser
    armed
    right 603
    menu file:dockDownloads
    armed
    right 647
    menu file:dockTrash
    armed
    key -k Escape
    menu closed
done
right 471
menu omacalc
right 471
menu closed
right 647
key -k Home -s 75 -k Down -s 75 -k Return
menu cove-trash
armed
key -k Escape
menu closed
right 548
menu zen-browser
kill "$windowpid"
wait "$windowpid" || true
windowpid=""
sleep .5
menu closed
for side in left right; do
    pointer set 512 400
    XDG_RUNTIME_DIR="$HOME/r" WAYLAND_DISPLAY=wayland-2 quickshell ipc -p "$HOME/lab" call lab side "$side"
    sleep .45
    if [[ $side == left ]]; then edge=0; inside=31; else edge=1023; inside=993; fi
    pointer set "$edge" 310
    sleep .4
    pointer set "$inside" 310
    pointer press button3
    pointer release button3
    menu folio
    armed
    key -k Escape
    menu closed
done
if grep -E 'ERROR scene:|WARN scene:|ReferenceError|TypeError' lab.log; then exit 1; fi
echo 'Nested Hyprland Dock menus passed. Outside click, keyboard, switching targets, confirmation dismissal, closing a client and both auto-hidden sides verified.'
