# shellcheck shell=bash
[[ "$HOME" == /tmp/cove-dock.* && "$WAYLAND_DISPLAY" == wayland-1 && "$XDG_RUNTIME_DIR" == "$HOME/run" ]] || exit 1
swaymsg 'output HEADLESS-1 pos 0 0, output HEADLESS-2 mode 1280x960 scale 1.25 pos 1024 0' >/dev/null
swaymsg -t get_outputs | jq -e 'length==2 and all(.[]; .rect.width==1024 and .rect.height==768)' >/dev/null
cat > "$HOME/lab/shell.qml" <<'QML'
import QtQuick
import Quickshell
ShellRoot {
    id: test
    property bool locked: false
    property alias arrangement: arrangement
    property var history: []
    property var defaults: ({})
    property bool shared: false
    function coveIcon(icon,id) { return Quickshell.iconPath(icon,true) }
    DockOrder { id: arrangement; home: Quickshell.env("HOME"); pins: ["folio"] }
    Variants {
        model: Quickshell.screens
        Dock {
            id: panel
            host: test
            workspace: modelData.name==="HEADLESS-1" ? 1 : 2
            clients: [
                {address:"aa",title:"One",workspace:{id:1},wayland:{appId:"omawrite"}},
                {address:"ab",title:"Two",workspace:{id:2},wayland:{appId:"omacalc"}}
            ]
            config: ({position:"bottom",visibility:"always",pinned:arrangement.pins})
            options: ({dockScope:test.shared ? 1 : 0})
            Timer {
                interval: 250; running: true; repeat: true
                onTriggered: console.log("OUTPUT",panel.modelData.name,panel.items.map(i=>i.id).join(","))
            }
        }
    }
    Timer { interval: 1600; running: true; onTriggered: test.shared=true }
}
QML
quickshell -p "$HOME/lab" --no-color >"$HOME/log" 2>&1 &
pid=$!
trap 'tail -25 "$HOME/log"' ERR
sleep 1
for i in 1 2; do grim -o "HEADLESS-$i" "$HOME/$i.png"; done
grep -q 'OUTPUT HEADLESS-1 cove-launchpad,folio,omawrite$' "$HOME/log"
grep -q 'OUTPUT HEADLESS-2 cove-launchpad,folio,omacalc$' "$HOME/log"
python3 -B - "$HOME" <<'PY'
from PIL import Image
import sys
for num,width,height in [(1,1024,768),(2,1280,960)]:
    image=Image.open(f"{sys.argv[1]}/{num}.png")
    assert image.size==(width,height)
    edge=image.crop((0,height*9//10,width,height))
    assert edge.getcolors(100) is None
PY
sleep 1.2
for i in 1 2; do grep -q "OUTPUT HEADLESS-$i cove-launchpad,folio,omawrite,omacalc$" "$HOME/log"; done
swaymsg 'output HEADLESS-2 disable' >/dev/null
sleep .5
swaymsg -t get_outputs | jq -e '[.[]|select(.active)]|length==1' >/dev/null
kill -0 "$pid"
grim -o HEADLESS-1 "$HOME/survivor.png"
swaymsg 'output HEADLESS-2 enable mode 1280x960 scale 1.25 transform 90 pos 1024 0' >/dev/null
sleep .8
swaymsg -t get_outputs | jq -e 'any(.[]; .name=="HEADLESS-2" and .active and .rect.width==768 and .rect.height==1024)' >/dev/null
grim -o HEADLESS-2 "$HOME/rotated.png"
kill -0 "$pid"
if grep -E 'WARN scene:|ERROR scene:|TypeError|ReferenceError|Binding loop' "$HOME/log"; then exit 1; fi
echo 'Both Dock scopes rendered on two outputs at 100% and 125%. Primary survived second output removal and portrait reconnection.'
exit 0
