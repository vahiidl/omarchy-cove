# shellcheck shell=bash
[[ "$HOME" == /tmp/cove-dock.* && "$WAYLAND_DISPLAY" == wayland-1 && "$XDG_RUNTIME_DIR" == "$HOME/run" ]] || exit 1
export OMARCHY_PATH=/usr/share/omarchy
mkdir -p "$HOME/native/plugin"
ln -s "$OMARCHY_PATH"/shell/{Commons,Ui,services,plugins} "$HOME/native/"
cp -r ui icons assets i18n *.qml "$HOME/native/plugin/"
# Freeze time in the fixture so a date rollover cannot change measured geometry.
sed -i "s/new Date()/new Date(2026,1,1,12,30,0)/g" "$HOME/native/plugin/Cove.qml"
sed -i "s/readonly property var trayItems:/property var trayItems:/;s/readonly property var studio:/property var studio:/;s/readonly property bool wired:.*/readonly property bool wired: true/" "$HOME/native/plugin/Cove.qml"
sed -i '/property real progress: 0/a\    onProgressChanged: console.log("PROGRESS",progress)' "$HOME/native/plugin/GlassPanel.qml"
for name in omarchy-capture-screenrecording omarchy-network-wifi omarchy-brightness-display omarchy-reminder omarchy-menu omarchy-bar-text-color; do cp "$HOME/bin/omarchy-shell" "$HOME/bin/$name"; done
cat > "$HOME/bin/bash" <<'STUB'
#!/bin/sh
if [ "$1" = -lc ] && [ "$4" = omarchy-tray-context-menu ]; then exec "$HOME/bin/omarchy-tray-context-menu" "$5"; fi
if [ "$1" = -lc ]; then exit 0; fi
exec /bin/bash "$@"
STUB
printf '#!/bin/sh\necho "$1" > "$HOME/context"\n' > "$HOME/bin/omarchy-tray-context-menu"
chmod +x "$HOME/bin/bash" "$HOME/bin/omarchy-tray-context-menu"
cat > "$HOME/native/shell.qml" <<'QML'
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "Ui" as Ui
import "plugins/bar" as Native
import "services" as Services
import "plugin" as Cove
ShellRoot {
    id: lab
    property var primary: null
    property var head: null
    property var apps: ["Steam","Orca","Hidden","App"].map((id,i)=>({
        id:id,icon:Qt.resolvedUrl("plugin/icons/"+["folio","omacalc","omawrite","omacalc"][i]+".svg").toString(),
        activate:()=>console.log("ACTIVATED",id),secondaryActivate:()=>console.log("MIDDLE",id)
    }))
    PanelWindow {
        anchors { left: true; right: true; top: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        Image { anchors.fill: parent; source: "plugin/assets/arc-dark.png"; fillMode: Image.PreserveAspectCrop }
    }
    Component {
        id: cove
        Cove.Cove {
            trayItems: lab.apps
            studio: ({menuOrder:["t:Steam","w:other:1","t:App","w:example:1","c:wifi","c:controls","c:clock","t:Orca","t:Hidden"],
                      menuModes:{"w:other:1":"drawer","t:Hidden":"hidden","t:Steam":"drawer","t:App":"drawer"}})
            onDrawerChanged: if (drawer) lab.head=this
            onGearChanged: if (gear) lab.primary=this
            onDisplayedPanelChanged: if (gear) console.log("CARD",displayedPanel)
            onImplicitWidthChanged: if (drawer && implicitWidth>27 && implicitWidth<108) console.log("REVEAL",implicitWidth)
        }
    }
    Component {
        id: example
        Ui.BarWidget {
            implicitWidth: testIcon.implicitWidth
            implicitHeight: barSize
            Ui.WidgetButton {
                id: testIcon
                anchors.fill: parent; bar: parent.bar
                text: parent.inTraySection ? "󰖐" : "󰒲"
                onPressed: console.log("NATIVE",parent.inTraySection)
            }
        }
    }
    Services.BarWidgetRegistry {
        id: registry
        Component.onCompleted: {
            register("vahid.cove",cove,{firstParty:false})
            register("example",example,{firstParty:false})
            register("other",example,{firstParty:false})
        }
    }
    Native.Bar {
        id: panel
        barWidgetRegistry: registry
        barConfig: ({position:"top",background:"none",layout:{
            left:[],right:[
              {id:"vahid.cove",control:"drawer",inlineTray:true,compactStatus:true,drawerWidgets:true,iconKeys:["t:App"]},
              {id:"example"},
              {id:"vahid.cove",control:"settings",compactStatus:true,inlineTray:true,clock:true,time24:true,settingsIcon:false,wifi:true,leadingDrawer:true,
               iconKeys:["c:controls","c:wifi","c:clock","t:Orca","t:Hidden"]}],
            tray:[{id:"vahid.cove",control:"overflow",inlineTray:true,compactStatus:true,iconKeys:["t:Steam"]},{id:"other"}],center:[]}})
    }
    Timer { id: resume; interval: 35; onTriggered: lab.primary.showPanel(1) }
    IpcHandler {
        target: "lab"
        function panel(): void { lab.primary.showPanel(1) }
        function hide(): void { lab.primary.panel=0 }
        function reopen(): void { lab.primary.panel=0; resume.start() }
        function remove(): void { lab.apps=lab.apps.filter(i=>i.id!=="Orca") }
        function report(): void { console.log("WIDTH",lab.primary.implicitWidth,lab.head.implicitWidth,lab.head.sectionHost.implicitWidth,lab.head.mapToItem(null,0,0).x) }
    }
}
QML
mkfifo "$HOME/run/actions"; exec 3<>"$HOME/run/actions"
python3 -B tests/dock-pointer.py &
mousepid=$!
quickshell -p "$HOME/native" --no-color >"$HOME/log" 2>&1 &
pid=$!
trap 'tail -30 "$HOME/log"' ERR
ipc() { quickshell ipc -p "$HOME/native" call lab "$1" >/dev/null; sleep .38; }
sleep 1.4
kill -0 "$pid"
ipc report
grim "$HOME/closed.png"
echo "set 1010 13" >&3; sleep .15
for button in button1 button2 button3; do
    echo "press $button" >&3; sleep .1; echo "release $button" >&3; sleep .22
done
grep -qx 'Orca' "$HOME/context"
# Only the unfixed edge moves. Click the real chevron on both passes.
click_slot() {
    local start
    start=$(awk '/WIDTH/{x=$NF}END{print int(x)}' "$HOME/log")
    echo "set $((start+13+27*$1)) 13" >&3; sleep .12
    echo "press button1" >&3; sleep .10; echo "release button1" >&3; sleep .30
}
click_slot 0
ipc report
grim "$HOME/open.png"
click_slot 1
click_slot 2
click_slot 3
click_slot 4
click_slot 0
ipc report
grim "$HOME/again.png"
# Wait for the settled frame instead of assuming a fixed GPU latency.
settled() {
    for attempt in {1..35}; do
        if [[ $(grep -c 'PROGRESS 1$' "$HOME/log" || true) -ge $1 ]]; then sleep .18; return 0; fi
        sleep .04
    done
    return 1
}
click_slot 3
settled 1
grim "$HOME/panel.png"
ipc reopen
settled 2
grim "$HOME/reopened.png"
ipc hide
grep -q 'REVEAL' "$HOME/log"
grep -q 'CARD 0' "$HOME/log"
ipc remove
ipc report
if [[ ${1:-} == --capture ]]; then
    for name in closed open panel reopened; do cp "$HOME/$name.png" "docs/captures/icons-$name.png"; done
fi
grep -q 'ACTIVATED Orca' "$HOME/log"
grep -q 'MIDDLE Orca' "$HOME/log"
grep -q 'ACTIVATED Steam' "$HOME/log"
grep -q 'ACTIVATED App' "$HOME/log"
grep -q 'NATIVE true' "$HOME/log"
grep -q 'NATIVE false' "$HOME/log"
python3 -B - "$HOME" <<'PYTEST'
from pathlib import Path
from PIL import Image,ImageChops
import sys
import re
folder=Path(sys.argv[1])
records=[list(map(float,row.split("WIDTH ")[1].split())) for row in (folder/"log").read_text().splitlines() if "WIDTH " in row]
closed,opened,again,removed=records
assert closed==again and closed[0]==opened[0]==removed[0]+27,records
assert closed[1:3]==[27,0] and opened[1:3]==[108,54] and closed[3]-opened[3]==81,records
a=Image.open(folder/"open.png").convert("RGB")
b=Image.open(folder/"panel.png").convert("RGB")
# Check the pinned widget and both system glyphs, excluding the moving clock.
x=int(closed[3])+27
for state in ("closed","again"):
    other=Image.open(folder/(state+".png")).convert("RGB")
    assert not ImageChops.difference(a,other).crop((x,0,x+81,26)).getbbox()
assert ImageChops.difference(a,b).crop((655,60,992,500)).getbbox()
again=Image.open(folder/"reopened.png").convert("RGB")
# Qt software compositing rounds translucent layers on a reversed transition.
diff=ImageChops.difference(b,again).crop((665,80,986,480))
assert max(peak for _,peak in diff.getextrema()) <= 3, diff.getextrema()
PYTEST
if grep -E 'WARN scene:|ERROR scene:|ReferenceError|TypeError|Binding loop|Cannot assign' "$HOME/log"; then exit 1; fi
grep -E 'WIDTH|ACTIVATED|MIDDLE' "$HOME/log"
echo 'Mixed tray and plugin bar with drawer and Control Center passed.'
exit 0
