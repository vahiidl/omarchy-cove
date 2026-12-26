# shellcheck shell=bash
[[ "$HOME" == /tmp/cove-dock.* && "$XDG_RUNTIME_DIR" == "$HOME/run" ]] || exit 1
export OMARCHY_PATH=/usr/share/omarchy
mkdir -p "$HOME/native" "$XDG_STATE_HOME/omarchy/current/theme"
ln -s "$OMARCHY_PATH"/shell/{Commons,Ui,services,plugins} "$HOME/native/"
cp -r ui icons Dock.qml DockOrder.qml FileStack.qml Motion.qml assets "$HOME/native/"
mkfifo "$HOME/run/actions"; exec 3<>"$HOME/run/actions"
python3 -B tests/dock-pointer.py &
mousepid=$!
trap 'tail -20 "$HOME/log"' ERR
for variant in stock cove; do
    cat > "$HOME/native/shell.qml" <<'QML'
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import "plugins/dock" as Native
ShellRoot {
    id: test
    property bool locked: false
    property alias arrangement: arrangement
    property var history: []
    property var defaults: ({})
    property var pins: ["folio","omacalc","omawrite","zen-browser"]
    function coveIcon(icon,id) { return Qt.resolvedUrl("icons/"+icon+".svg").toString() }
    Component.onCompleted: Commons.Style.applyRoundingOption({int:15})
QML
    if [[ $variant == stock ]]; then
        cat >> "$HOME/native/shell.qml" <<'QML'
    ListModel { id: pinsModel; Component.onCompleted: test.pins.forEach(k=>append({key:k})) }
    QtObject {
        id: adapter
        property string position: "bottom"
        property bool vertical: false
        property string visibility: "always"
        property string background: "glassy"
        property alias itemModel: pinsModel
        property var modes: ({})
        property string moveEdge: ""
        function isFloating(id) { return true }
        function readMode(id) {}
        function itemFor(k) { return {key:k,name:k,windows:[],pinned:true} }
        function iconFor(item) { return test.coveIcon(item.key,item.key) }
        function isLaunching(k) { return false }
    }
    Native.DockWindow { id: panel; dock: adapter }
QML
    else
        cat >> "$HOME/native/shell.qml" <<'QML'
    DockOrder { id: arrangement; home: Quickshell.env("HOME"); pins: test.pins }
    Dock {
        id: panel; modelData: Quickshell.screens[0]; host: test
        config: ({position:"bottom",visibility:"always",pinned:test.pins})
        options: ({dockSize:.44,magnification:.75,dockFiles:false})
        workspace: 1
        clients: changing.running ? [
            {address:"aa",title:"One",workspace:{id:1},wayland:{appId:"omawrite"}},
            {address:"bb",title:"Two",workspace:{id:2},wayland:{appId:"omacalc"}}
        ] : []
    }
    Timer { id: changing; interval: 100; repeat: true; onTriggered: panel.workspace=3-panel.workspace }
    IpcHandler { target: "lab"; function switchDesktops():void { changing.start() } }
QML
    fi
    if [[ $variant == stock ]]; then sed -i '/property alias arrangement/d' "$HOME/native/shell.qml"; fi
    echo '    Timer { running: true; interval: 750; onTriggered: console.log("VISIBLE",panel.visible,panel.width,panel.height) }' >> "$HOME/native/shell.qml"
    echo '}' >> "$HOME/native/shell.qml"
    echo "set 20 20" >&3
    quickshell -p "$HOME/native" --no-color >"$HOME/log" 2>&1 &
    pid=$!
    sleep 1.4
    grep 'VISIBLE true' "$HOME/log"
    if grep -E 'TypeError|ReferenceError|Unable to assign|Cannot open' "$HOME/log"; then exit 1; fi
    python3 -B tests/bench.py "$pid" "$variant"
    kill "$pid"; wait "$pid" || true
    pid=""
done
exit 0
