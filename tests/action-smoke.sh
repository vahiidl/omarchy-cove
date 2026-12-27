# shellcheck shell=bash
# Loaded by dock-smoke.sh only. No control of a real Hyprland session.
[[ "$HOME" == /tmp/cove-dock.* && "$WAYLAND_DISPLAY" == wayland-1 && "$XDG_RUNTIME_DIR" == "$HOME/run" ]] || exit 1
export OMARCHY_PATH=/usr/share/omarchy
mkdir -p "$HOME/native/plugin"
ln -s "$OMARCHY_PATH"/shell/{Commons,Ui,services,plugins} "$HOME/native/"
cp -r ui icons assets i18n Cove.qml Studio.qml Devices.qml DeviceControls.qml SystemHub.qml desktop_settings.py StatusIcons.qml FileStack.qml Wallpapers.qml PanelHost.qml GlassPanel.qml BlurState.qml CaptureState.qml ControlCenter.qml "$HOME/native/plugin/"
for command in omarchy-network-wifi omarchy-brightness-display; do cp "$HOME/bin/omarchy-shell" "$HOME/bin/$command"; done
printf '#!/bin/sh\necho "MIN $1" >>"$HOME/calls"\n' > "$HOME/bin/omarchy-hyprland-window-minimize"
cat > "$HOME/bin/omarchy-capture-screenrecording" <<'STUB'
#!/bin/bash
if [[ $1 == --status ]]; then test -f "$HOME/recording"; exit; fi
echo "RECORD $*" >> "$HOME/calls"
STUB
printf '#!/bin/sh\necho "MENU $*" >>"$HOME/calls"\n' > "$HOME/bin/omarchy-menu"
printf '#!/bin/sh\necho "REMIND $*" >>"$HOME/calls"\n' > "$HOME/bin/omarchy-reminder"
printf '#!/bin/sh\necho "SHELL $*" >>"$HOME/calls"\n' > "$HOME/bin/omarchy-shell"
chmod +x "$HOME/bin/"*
echo 'print("""{"wallpaper":1,"appearance":1,"tracking":0,"scroll":1,"padScroll":0.4}""")' > "$HOME/native/plugin/cove.py"
sed -i 's|^import Quickshell.Hyprland$|import "Mock.js" as Hyprland|' "$HOME/native/plugin/Cove.qml"
cat > "$HOME/native/plugin/Mock.js" <<'JS'
var workspaces={values:[]}, focusedWorkspace={id:2}, focusedMonitor={activeWorkspace:focusedWorkspace}
var toplevels={values:[{address:"abc1",title:"Cove System Settings",workspace:{id:2},lastIpcObject:{class:"org.quickshell"}}]}
function dispatch(cmd) { console.log("DISPATCH",cmd) }
JS
cat > "$HOME/native/shell.qml" <<'QML'
import QtQuick
import Quickshell
import Quickshell.Io
import "plugin" as Plugin
ShellRoot {
    Plugin.Cove { id: widget; opened: true }
    IpcHandler {
        target: "lab"
        function recorded(): void { cc.recorder={recording:true}; cc.reminders=2 }
        function drop(): void { files.acceptFiles(["file://"+Quickshell.env("HOME")+"/test%20file.txt"]) }
        function invalid(): void { files.acceptFiles(["https://example.invalid/x","file:///"]) }
    }
    FloatingWindow {
        title: "Test actions"
        implicitWidth: 820; implicitHeight: 680; color: "#292930"
        Plugin.ControlCenter {
            id: cc; x: 15; y: 12; width: 368; quiet: false; ink: "white"
            placements: ({wifi:true,bluetooth:true,battery:true})
            onClosePanel: console.log("CLOSED CENTER")
            onOpenSettings: section=>console.log("SETTINGS",section)
        }
        QtObject {
            id: dummy
            property var host: ({locked:false})
            property string contextId: ""
            onContextIdChanged: if (!contextId) files.reset()
            property var options: ({})
            property int width: 820
            property int height: 680
            property int thickness: 64
            property bool dark: true
            property bool vertical: false
            property color ink: "white"
        }
        Plugin.FileStack {
            id: files; x: 400; y: 50; dock: dummy
            visible: !!dummy.contextId
            onPendingChanged: console.log("PENDING",pending.length)
        }
        Timer { interval: 800; running: true; onTriggered: console.log("RECORD_Y",Math.round(cc.y+cc.height-12)) }
    }
}
QML
mkfifo "$HOME/run/actions"; exec 3<>"$HOME/run/actions"
python3 -B tests/dock-pointer.py &
mousepid=$!
quickshell -p "$HOME/native" --no-color >"$HOME/log" 2>&1 &
pid=$!
trap 'tail -30 "$HOME/log"; cat "$HOME/calls" 2>/dev/null || true' ERR
sleep 1.6
click() {
    echo "set $1 $2" >&3; sleep .1
    echo "press button1" >&3; sleep .06
    echo "release button1" >&3; sleep .23
}
swaymsg '[title="^Test actions$"] move position 0 0; [title="^Cove System Settings$"] move position 80 20, focus' >/dev/null
click 149 45
click 149 45
click 127 45
click 105 45
[[ $(grep -c 'DISPATCH hl.dsp.window.fullscreen.*address:0xabc1.*maximized.*toggle' "$HOME/log") == 2 ]]
grep -qx 'MIN 0xabc1' "$HOME/calls"
swaymsg -t get_tree | jq -e '[..|objects|select(.name?=="Cove System Settings")]|length==0' >/dev/null
for x in 42 105 168 231 294 357; do click "$x" "$(awk '/RECORD_Y/{print $NF}' "$HOME/log")"; done
grep -qx 'MENU summon trigger.capture.screenrecord' "$HOME/calls"
grep -qx 'REMIND -i' "$HOME/calls"
grep -qx 'SHELL shell summon omarchy.clipboard' "$HOME/calls"
for section in 15 0 -1; do grep -q "SETTINGS $section$" "$HOME/log"; done
grep -q 'CLOSED CENTER' "$HOME/log"
printf 'sample' > "$HOME/test file.txt"
lab_call() { qs ipc -p "$HOME/native" call lab "$1"; sleep .2; }
lab_call recorded
for x in 42 105; do click "$x" "$(awk '/RECORD_Y/{print $NF}' "$HOME/log")"; done
grep -qx 'RECORD --stop-recording' "$HOME/calls"
grep -qx 'MENU summon trigger.reminder' "$HOME/calls"
lab_call invalid
if grep -q 'PENDING 1' "$HOME/log"; then exit 1; fi
lab_call drop
grep -q 'PENDING 1' "$HOME/log"
click 535 137
grep -q 'PENDING 0' "$HOME/log"
test -f "$HOME/test file.txt"
lab_call drop
click 625 137
test ! -e "$HOME/test file.txt"
test -f "$XDG_DATA_HOME/Trash/info/test file.txt.trashinfo"
mv "$XDG_DATA_HOME/Trash/files/test file.txt" "$HOME/test file.txt"
grep -qx 'sample' "$HOME/test file.txt"
if grep -E 'WARN scene:|ERROR scene:|ReferenceError|TypeError|Binding loop' "$HOME/log"; then exit 1; fi
echo 'Settings traffic lights, recorder handoff and Trash cancel/confirm passed.'
exit 0
