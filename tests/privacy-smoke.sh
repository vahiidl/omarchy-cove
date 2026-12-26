# shellcheck shell=bash
[[ "$HOME" == /tmp/cove-dock.* && "$WAYLAND_DISPLAY" == wayland-1 && "$XDG_RUNTIME_DIR" == "$HOME/run" ]] || exit 1
cp CaptureState.qml "$HOME/lab/"
cat > "$HOME/bin/omarchy-capture-screenrecording" <<'STUB'
#!/bin/sh
[ "$1" = "--status" ] && [ -f "$XDG_RUNTIME_DIR/omarchy-screenrecord-pid" ]
STUB
chmod +x "$HOME/bin/omarchy-capture-screenrecording"
cat > "$HOME/lab/shell.qml" <<'QML'
import QtQuick
import Quickshell
ShellRoot {
    id: lab
    property bool locked: false
    property bool privateSession: capture.protectedView
    property alias arrangement: arrangement
    property var history: []
    property var defaults: ({})
    function coveIcon(icon,id) { return Quickshell.iconPath(icon,true) }
    DockOrder { id: arrangement; home: Quickshell.env("HOME"); pins: ["folio"] }
    CaptureState { id: capture; locked: lab.locked }
    Dock {
        id: panel; host: lab; modelData: Quickshell.screens[0]
        workspace: 1
        clients: [{address:"aa",title:"Secret",workspace:{id:1},wayland:{appId:"folio"}}]
        config: ({position:"bottom",visibility:"always",pinned:arrangement.pins})
        options: ({dockFiles:false})
    }
    function check(ok,what) { if (!ok) console.error("FAILED",what) }
    function title() { return panel.items.find(r=>r.id==="folio").windows[0].title }
    function toast() { arrangement.finish({undo:{pins:["folio"]},order:[],appsIndex:arrangement.appsIndex}) }
    Timer {
        property int tick: 0
        interval: 100; repeat: true; running: true
        onTriggered: {
            ++tick
            if (tick===3) {
                lab.check(lab.title()==="Secret","initial title")
                capture.captureEvent("1,window")
                lab.check(!lab.privateSession,"internal previews")
                panel.contextId="folio"
                capture.captureEvent("1,monitor")
                capture.captureEvent("1,region")
                capture.captureEvent("0,region")
                lab.check(!panel.contextId && !panel.previewsAllowed && lab.title()!=="Secret","shield")
                capture.captureEvent("0,monitor")
                lab.check(panel.previewsAllowed,"stop")
                capture.manual=true
                lab.locked=true
                capture.manual=false
                lab.check(!panel.visible && !panel.previewsAllowed,"lock")
                lab.locked=false
                for (let i=0;i<20;i++) { panel.contextId="folio"; panel.workspace=2; lab.check(!panel.contextId,"stale menu"); panel.workspace=1 }
                lab.toast()
                console.log("TOAST START")
            }
            if (tick===19) lab.check(!!arrangement.undoChange,"early expiry")
            if (tick===26) {
                lab.check(!arrangement.undoChange,"two second expiry")
                lab.check(capture.recording && !panel.previewsAllowed,"recording")
                console.log("STOP RECORDING")
                lab.toast()

            }
            if (tick===50) {
                lab.check(panel.previewsAllowed,"recorder exit")
                lab.check(!!arrangement.undoChange,"hover")
                console.log("LEAVE TOAST")
            }
            if (tick===60) {
                lab.check(!arrangement.undoChange,"release")
                console.log("PRIVACY PASS")
                Qt.quit()
            }
        }
    }
}
QML
mkfifo "$XDG_RUNTIME_DIR/actions"; exec 3<>"$XDG_RUNTIME_DIR/actions"
python3 -B tests/dock-pointer.py &
mousepid=$!
quickshell -p "$HOME/lab" --no-color >"$HOME/log" 2>&1 &
pid=$!
trap 'tail -30 "$HOME/log"' ERR
for phase in "TOAST START" "STOP RECORDING" "LEAVE TOAST" "PRIVACY PASS"; do
    for attempt in {1..120}; do [[ -f "$HOME/log" ]] && grep -q "$phase" "$HOME/log" && break; kill -0 "$pid"; sleep .06; done
    grep -q "$phase" "$HOME/log"
    if [[ $phase == "TOAST START" ]]; then echo 12345 > "$XDG_RUNTIME_DIR/omarchy-screenrecord-pid"; fi
    if [[ $phase == "STOP RECORDING" ]]; then
        mv "$XDG_RUNTIME_DIR/omarchy-screenrecord-pid" "$HOME/stopped"
        echo "set 512 654" >&3
    fi
    if [[ $phase == "LEAVE TOAST" ]]; then echo "set 10 10" >&3; fi
done
wait "$pid"
if grep -E 'FAILED|WARN scene:|ERROR scene:|ReferenceError|TypeError|Binding loop' "$HOME/log"; then exit 1; fi
echo 'Toast timeout, hold and release, rapid workspace changes, lock and simulated recording and sharing passed.'
exit 0
