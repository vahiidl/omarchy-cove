# shellcheck shell=bash
[[ "$HOME" == /tmp/cove-dock.* && "$WAYLAND_DISPLAY" == wayland-1 && "$XDG_RUNTIME_DIR" == "$HOME/run" ]] || exit 1
cat > "$HOME/lab/shell.qml" <<'QML'
import QtQuick
import Quickshell
ShellRoot {
    id: test
    property bool locked: false
    property alias arrangement: arrangement
    property var recentApps: ["omawrite","folio"]
    property var history: []
    property var defaults: ({})
    property var badges: new Map([["folio",3]])
    function coveIcon(icon,id) { return Quickshell.iconPath(icon,true) }
    function activate(targets) { console.log("FOCUS",targets[0].address) }
    function showOverview(app) { console.log("OVERVIEW",app) }
    DockOrder { id: arrangement; home: Quickshell.env("HOME"); pins: ["folio"] }
    Dock {
        id: panel
        modelData: Quickshell.screens[0]
        workspace: 1
        clients: [
            {address:"aa",title:"One",workspace:{id:1},wayland:{appId:"folio"}},
            {address:"ab",title:"Two",workspace:{id:1},wayland:{appId:"folio"}},
            {address:"ac",title:"Three",workspace:{id:2},wayland:{appId:"omacalc"}},
            {address:"ad",title:"Tray",workspace:{id:1},wayland:{appId:"tray"},lastIpcObject:{hidden:true}},
            {address:"ae",title:"Other",workspace:{id:1},lastIpcObject:{class:"unlisted"}},
            {address:"af",title:"Cove System Settings",workspace:{id:-2,name:"special:minimized"},
                lastIpcObject:{class:"org.quickshell",tags:["omarchy-minimized-from-1"]}}
        ]
        config: ({position:"bottom",visibility:"always",pinned:arrangement.pins})
        options: ({dockSize:0.44,dockFiles:true,magnification:0})
        host: test
    }
    Timer {
        property int stage: 0
        repeat: true; running: true; interval: 550
        onTriggered: {
            stage++
            const ids=panel.items.map(i=>i.id)
            if (stage===2) {
                console.log("CURRENT",ids.join(","))
                const extra=panel.items.find(i=>i.id==="window:ab")
                if (extra) panel.click(extra,false)
                panel.options={dockScope:1,dockFiles:true,magnification:0}
            }
            if (stage===3) {
                console.log("ALL",ids.join(","))
                panel.workspace=2
            }
            if (stage===4) {
                console.log("SWITCH",ids.join(","))
                panel.options={dockScope:0,separatePins:true,dockFiles:true}
            }
            if (stage===5) {
                console.log("OTHER",ids.join(","))
                panel.arrangement.togglePin("omacalc")
            }
            if (stage===6) {
                console.log("LOCAL",panel.pins.join(","),arrangement.pins.join(","))
                panel.workspace=1
            }
            if (stage===7) {
                console.log("BACK",panel.pins.join(","))
                panel.options={dockScope:0,studio:{recentApps:true},windowPreviews:true}
                panel.labelId="cove-settings"
            }
            if (stage===8) {
                console.log("RECENT",panel.items.filter(i=>i.recent).map(i=>i.id).join(","))
                panel.labelId=""
                test.locked=true
            }
            if (stage===9) {
                console.log("LOCKED",panel.visible)
                Qt.quit()
            }
        }
    }
}
QML
timeout 10 quickshell -p "$HOME/lab" --no-color >"$HOME/log" 2>&1 || { tail -30 "$HOME/log"; exit 1; }
grep -E 'CURRENT|ALL |SWITCH|OTHER|FOCUS|LOCAL|BACK|RECENT|LOCKED|WARN scene:|Error:' "$HOME/log"
grep -q 'CURRENT cove-launchpad,folio,unlisted,cove-settings,window:ab' "$HOME/log"
grep -q 'RECENT omawrite$' "$HOME/log"
grep -q 'LOCKED false' "$HOME/log"
grep -q 'FOCUS ab' "$HOME/log"
grep -q 'ALL cove-launchpad,folio,omacalc,unlisted,cove-settings,window:ab' "$HOME/log"
grep -q 'SWITCH cove-launchpad,folio,omacalc,unlisted,cove-settings,window:ab' "$HOME/log"
grep -q 'OTHER cove-launchpad,folio,omacalc$' "$HOME/log"
grep -q 'LOCAL folio,omacalc folio$' "$HOME/log"
grep -q 'BACK folio$' "$HOME/log"
if grep -E 'WARN scene:|TypeError|ReferenceError' "$HOME/log"; then exit 1; fi
exit 0
