# shellcheck shell=bash
# Loaded by dock-smoke.sh only after switching to a private Sway socket.
[[ "$HOME" == /tmp/cove-dock.* && "$WAYLAND_DISPLAY" == wayland-1 && "$XDG_RUNTIME_DIR" == "$HOME/run" ]] || exit 1
export XDG_DATA_DIRS="$HOME/entries"
mkdir -p "$XDG_DATA_HOME/Trash/files" "$HOME/Downloads"
touch "$XDG_DATA_HOME/Trash/files/example" "$HOME/Downloads/Latest.txt"
cp "$HOME/bin/omarchy-shell" "$HOME/bin/xdg-user-dir"
printf '#!/bin/sh\nif [ "$3" = inode/directory ]; then echo folio.desktop; fi\n' >"$HOME/bin/xdg-mime"
chmod +x "$HOME/bin/xdg-mime"
cp settings_data.py "$HOME/lab/"
for cmd in gio hyprctl; do
    printf '#!/bin/sh\necho "$*" >>"$HOME/%s.calls"\n' "$cmd" >"$HOME/bin/$cmd"
    chmod +x "$HOME/bin/$cmd"
done
cat > "$HOME/lab/shell.qml" <<'QML'
import QtQuick
import Quickshell
ShellRoot {
    id: test
    property bool locked: false
    property alias arrangement: arrangement
    property var defaults: ({})
    property var prefs: ({dockSize:.44,magnification:.95,dockFiles:true,windowPreviews:false})
    function coveIcon(icon,id) { return Qt.resolvedUrl("icons/"+icon+".svg").toString() }
    function adjust(changes) {
        console.log("SAVE",JSON.stringify(changes))
        prefs=Object.assign({},prefs,changes)
    }
    DockOrder { id: arrangement; home: Quickshell.env("HOME"); pins: ["folio"] }
    Dock {
        id: panel
        modelData: Quickshell.screens[0]
        workspace: 1
        clients: [
            {address:"aa",title:"One",workspace:{id:1},wayland:{appId:"folio"}},
            {address:"0xab",title:"Two",workspace:{id:1},wayland:{appId:"folio"}},
            {address:"ac",title:"Other",workspace:{id:2},wayland:{appId:"omacalc"}}
        ]
        config: ({position:"bottom",visibility:"always",pinned:arrangement.pins})
        options: test.prefs
        host: test
        Component.onCompleted: console.log("HYPRLAND_GRAB",useFocusGrab)
        onContextIdChanged: console.log("MENU",contextId || "closed")
        onSpreadChanged: if (spread>0 && fileMenu) console.log("SHIFT",spread)
        onLengthChanged: console.log("LENGTH",length)
    }
}
QML
mkfifo "$HOME/run/actions"; exec 3<>"$HOME/run/actions"
python3 -B tests/dock-pointer.py &
mousepid=$!
quickshell -p "$HOME/lab" --no-color >"$HOME/log" 2>&1 &
pid=$!
trap 'tail -32 "$HOME/log"; cat "$HOME"/*.calls 2>/dev/null || true' ERR
sleep 1
grep -q "HYPRLAND_GRAB false" "$HOME/log"
pointer() { echo "$*" >&3; sleep .13; }
click() { pointer set "$1" "$2"; pointer press "$3"; pointer release "$3"; sleep .17; }
menu() { [[ $(grep 'MENU' "$HOME/log" | tail -1) == *"MENU $1" ]]; }
# Three app slots followed by Downloads and Trash. The last app is an extra window.
pointer set 409 728
sleep .35
grim "$HOME/magnified.png"
pointer set 629 728
sleep .35
grim "$HOME/before.png"
click 629 728 button3
menu file:dockTrash
grim "$HOME/trash.png"
wtype -s 150 -k Escape
sleep .25
menu closed
click 629 728 button3
menu file:dockTrash
wtype -s 150 -k Home -k Down -k Return
sleep .25
menu cove-trash
grim "$HOME/confirm.png"
click 373 661 button1
menu cove-trash
[[ ! -e "$HOME/gio.calls" ]]
click 419 661 button1
menu closed
[[ ! -e "$HOME/gio.calls" ]]
click 629 728 button3
click 629 596 button1
click 516 661 button1
menu closed
[[ $(cat "$HOME/gio.calls") == 'trash --empty' ]]
click 629 728 button3
click 629 562 button1
[[ $(tail -1 "$HOME/gio.calls") == "open $XDG_DATA_HOME/Trash/files" ]]
click 629 728 button1
[[ $(grep -Fxc "open $XDG_DATA_HOME/Trash/files" "$HOME/gio.calls") == 2 ]]
click 574 728 button3
menu file:dockDownloads
grim "$HOME/downloads.png"
click 574 596 button1
menu cove-downloads
click 574 728 button1
menu closed
# A request to close one window must never reach its sibling.
click 503 728 button3
menu window:0xab
click 503 651 button1
[[ $(cat "$HOME/hyprctl.calls") == 'dispatch hl.dsp.window.close({ window = "address:0xab" })' ]]
click 448 728 button3
menu folio
grim "$HOME/quit.png"
click 448 651 button1
[[ $(grep -c 'window.close' "$HOME/hyprctl.calls") == 3 ]]
[[ $(grep -c 'address:0xaa' "$HOME/hyprctl.calls") == 1 ]]
[[ $(grep -c 'address:0xab' "$HOME/hyprctl.calls") == 2 ]]
# Move out of the app wave before checking stable file positions.
pointer set 574 728
sleep .25
grim "$HOME/before-downloads.png"
click 574 728 button3
grim "$HOME/after-downloads.png"
click 574 630 button1
grep -q 'SAVE {"dockDownloads":false}' "$HOME/log"
grep -q 'LENGTH 258' "$HOME/log"
click 602 728 button3
menu file:dockTrash
click 602 630 button1
grep -q 'SAVE {"dockTrash":false}' "$HOME/log"
grep -q 'LENGTH 199' "$HOME/log"
if grep -E 'SHIFT|WARN scene:|ERROR scene:|TypeError|ReferenceError' "$HOME/log"; then exit 1; fi
python3 -B - "$HOME" <<'PY'
from PIL import Image, ImageChops
from pathlib import Path
import sys
home=Path(sys.argv[1])
def shelf(name):
    return Image.open(home/name).crop((0,695,1024,768)).convert("RGB")
# The badge must translate with the can when a nearby app magnifies.
def badge_center(path):
    img=shelf(path)
    pixels=[x for x in range(600,698) for y in range(73)
            if sum(abs(a-b) for a,b in zip(img.getpixel((x,y)),(75,100,126))) < 5]
    assert len(pixels)>20, path
    return sum(pixels)/len(pixels)
assert badge_center("magnified.png")-badge_center("before.png")>10
assert not ImageChops.difference(shelf("before.png"),shelf("trash.png")).getbbox()
assert not ImageChops.difference(shelf("before-downloads.png"),shelf("after-downloads.png")).getbbox()
PY
# A vertical shelf and a desktop entry with its own Quit action.
kill "$pid"
wait "$pid" || true
sed -i 's/position:"bottom"/position:"left"/' "$HOME/lab/shell.qml"
printf '#!/bin/sh\ntouch "$HOME/native-quit"\n' >"$HOME/bin/quit-stub"
chmod +x "$HOME/bin/quit-stub"
cat >> "$XDG_DATA_HOME/applications/folio.desktop" <<DESKTOP
Actions=Quit;

[Desktop Action Quit]
Name=Quit
Exec=$HOME/bin/quit-stub
DESKTOP
quickshell -p "$HOME/lab" --no-color >>"$HOME/log" 2>&1 &
pid=$!
sleep 1
grep -q "HYPRLAND_GRAB false" "$HOME/log"
click 39 501 button3
menu file:dockTrash
click 177 484 button1
menu cove-trash
click 150 515 button1
menu closed
[[ $(wc -l < "$HOME/gio.calls") == 3 ]]
click 39 320 button3
menu folio
click 180 456 button1
menu closed
[[ -f "$HOME/native-quit" && ! -e "$HOME/launched" ]]
[[ $(grep -c 'window.close' "$HOME/hyprctl.calls") == 3 ]]
if grep -E 'WARN scene:|ERROR scene:|TypeError|ReferenceError' "$HOME/log"; then exit 1; fi
if [[ ${1:-} == --capture ]]; then
    for name in trash confirm downloads quit; do cp "$HOME/$name.png" "docs/captures/context-$name.png"; done
fi
echo 'Dock menu targets, Quit, Close Window, Trash confirmation, stable width and independent removal passed'
exit 0
