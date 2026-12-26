# shellcheck shell=bash
[[ "$HOME" == /tmp/cove-dock.* && "$WAYLAND_DISPLAY" == wayland-1 && "$XDG_RUNTIME_DIR" == "$HOME/run" ]] || exit 1
cp Overview.qml "$HOME/lab/"
cat > "$HOME/lab/shell.qml" <<'QML'
import QtQuick
import Quickshell
ShellRoot {
    id: test
    property bool locked: false
    property bool overview: true
    property var prefs: ({})
    property var defaults: ({})
    property var shellConfig: ({})
    property string filterApp: ""
    property var addedSpaces: [2]
    function coveIcon(icon,id) { return Qt.resolvedUrl("icons/"+icon+".svg").toString() }
    function moveWindow(client,id) { console.log("MOVED",client.address,id) }
    function activate(targets) { console.log("FOCUS",targets[0].address) }
    Overview {
        host: test
        clients: [
            {address:"aa",title:"One",workspace:{id:1},lastIpcObject:{class:"folio"}},
            {address:"ab",title:"Two",workspace:{id:1},lastIpcObject:{class:"omawrite"}},
            {address:"ac",title:"Three",workspace:{id:2},lastIpcObject:{class:"omacalc"}}
        ]
    }
}
QML
mkfifo "$HOME/run/actions"; exec 3<>"$HOME/run/actions"
python3 -B tests/dock-pointer.py &
mousepid=$!
quickshell -p "$HOME/lab" --no-color >"$HOME/log" 2>&1 &
pid=$!
sleep 1.4
pointer() { echo "$*" >&3; sleep .19; }
pointer set 185 265
pointer press button1
pointer set 270 217
pointer set 410 136
pointer set 555 70
grim "$HOME/overview.png"
pointer release button1
pointer set 505 284
pointer press button1
pointer release button1
grep -E "MOVED|FOCUS|WARN scene:" "$HOME/log"
grep -q 'MOVED aa 2' "$HOME/log"
grep -q 'FOCUS ab' "$HOME/log"
if grep -E 'WARN scene:|ERROR scene:|TypeError|ReferenceError|FOCUS aa' "$HOME/log"; then exit 1; fi
if [[ ${1:-} == --capture ]]; then cp "$HOME/overview.png" docs/captures/overview-drag.png; fi
exit 0
