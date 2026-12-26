# shellcheck shell=bash
# Loaded only by hyprland-smoke.sh after its private compositor starts.
[[ "$HOME" == /tmp/cove-dock.* && "$XDG_RUNTIME_DIR" == "$HOME/run" && -S run/wayland-2 ]] || exit 1
mkdir glass
cp "$project"/{BlurState,PanelHost,GlassPanel}.qml glass/
ln -s /usr/share/omarchy/shell/Commons glass/
printf '#!/bin/sh\necho \x27{"bool":true}\x27\n' >bin/hyprctl
cat > glass/shell.qml <<'QML'
import QtQuick
import Quickshell
import Quickshell.Wayland
ShellRoot {
    id: demo
    QtObject {
        id: bar
        property int barSize: 28
        property bool sessionLocked: false
        property var activePopout: null
        function requestPopout(value) { activePopout=value }
        function releasePopout(value) { activePopout=null }
        function close() { console.log("CLOSE GLASS"); card.open=false }
    }
    PanelWindow {
        anchors { left: true; top: true; right: true; bottom: true }
        WlrLayershell.layer: WlrLayer.Background
        exclusionMode: ExclusionMode.Ignore
        color: "black"
        Repeater {
            model: 128
            Rectangle { required property int index; width: 4; height: parent.height; x: index*8; color: "white" }
        }
        Rectangle { width: 1024; height: 55; y: 180; color: "#cc3020" }
    }
    PanelWindow {
        anchors { top: true; left: true; right: true }
        implicitHeight: 28
        exclusionMode: ExclusionMode.Ignore
        color: "#27272e"
        Item { id: handle; x: 496; width: 32; height: 28 }
        PanelHost {
            id: card
            bar: barObject; owner: barObject; anchorItem: handle; open: true
            studio: ({panelGlass:25})
            contentWidth: 340; contentHeight: 300
            page: Item {}
            onDismissed: console.log("DISMISSED",surface.progress,surface.armed,!!demo.barObject.activePopout)
        }
        Timer {
            running: true; interval: 600
            onTriggered: console.log("GLASS",card.surface?.opaque,card.surface?.left,card.surface?.cardWidth,card.surface?.armed,card.surface?.bodyItem.activeFocus)
        }
    }
    property alias barObject: bar
}
QML
sed -i 's/bar: barObject; owner: barObject/bar: demo.barObject; owner: demo.barObject/' glass/shell.qml
XDG_RUNTIME_DIR="$HOME/r" WAYLAND_DISPLAY=wayland-2 HYPRLAND_INSTANCE_SIGNATURE="$instance" quickshell -p "$HOME/glass" --no-color >glass.log 2>&1 &
pid=$!
trap 'tail -20 glass.log' ERR
for i in {1..60}; do grep -q 'GLASS false' glass.log && break; sleep .08; done
grep -q 'GLASS false 342 340' glass.log
WAYLAND_DISPLAY=wayland-2 grim glass.png
python3 -B - <<'PY'
from PIL import Image,ImageStat
im=Image.open("glass.png").convert("RGB")
def stats(x,y):
    return ImageStat.Stat(im.crop((x,y,x+144,y+28)))
outside=stats(100,110).stddev[1]
inside=stats(420,110).stddev[1]
color=abs(stats(420,192).mean[0]-stats(420,110).mean[0])
print(f"Stripe contrast outside {outside:.2f}, behind glass {inside:.2f}, color transmission {color:.2f}")
assert outside>85 and inside<outside*.1 and color>8, "Expected real backdrop blur with color transmission"
PY
if grep -E 'ERROR scene:|WARN scene:|ReferenceError|TypeError' glass.log; then exit 1; fi
if [[ -d "$project/docs/captures" ]]; then cp glass.png "$project/docs/captures/blur-test.png"; fi
echo "set 510 176" >&3; sleep .22
WAYLAND_DISPLAY=wayland-2 wtype -s 120 -k Escape
sleep .3
grep -q 'CLOSE GLASS' glass.log
grep -q 'DISMISSED 0 false false' glass.log
echo 'Panel dismissed, input grab and popout owner released.'
kill "$pid"; wait "$pid" || true
pid=""
# Inspect the actual panel on a patterned wallpaper with staged device states.
# Keep the preview on the same isolated Wayland display as the stripe test.
cp "$project/ControlCenter.qml" "$project/settings_data.py" glass/
cp -r "$project/ui" glass/
ln -s "$project/assets" glass/
for program in omarchy-reminder omarchy-brightness-display omarchy-capture-screenrecording; do cp bin/omarchy-shell "bin/$program"; done
# Supply only sample data in the disposable QML copy.
sed -i '
  s/readonly property var sink: Pipewire.defaultAudioSink/readonly property var sink: ({id:10,isSink:true,description:"Desk Speakers",audio:{volume:.62,muted:false}})/
  s/readonly property var mic: Pipewire.defaultAudioSource/readonly property var mic: ({id:11,isSink:false,description:"Studio Microphone",audio:{volume:.7,muted:true}})/
  s/readonly property var adapter: Bluetooth.defaultAdapter/readonly property var adapter: ({enabled:true})/
  s/readonly property var wifi: .*/readonly property var wifi: ({radio:"on",connected:true,ssid:"Studio"})/
  /ssid:wireless/d
  s/property int display: -1/property int display: 76/
  s/readonly property var players: Mpris.players.values/readonly property var players: [{identity:"Music",trackTitle:"Pacific Coast",trackArtist:"Morning radio",canGoPrevious:true,canGoNext:true,canTogglePlaying:true,isPlaying:true}]/
  /PwObjectTracker/d
  s/nodes: center.audioNodes;/nodes: [center.sink,center.mic,{id:20,isStream:true,isSink:true,name:"Music",audio:{volume:.74}},{id:21,isStream:true,isSink:true,name:"Browser",audio:{volume:.33}}];/
' glass/ControlCenter.qml
cat >glass/shell.qml <<'QML'
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs.Commons as Commons
ShellRoot {
    id: demo
    QtObject {
        id: hostBar
        property int barSize: 28
        property bool sessionLocked: false
        property var activePopout: null
        function requestPopout(value) { activePopout=value }
        function releasePopout(value) { activePopout=null }
        function close() { card.open=false }
    }
    PanelWindow {
        anchors { left: true; top: true; right: true; bottom: true }
        WlrLayershell.layer: WlrLayer.Background
        exclusionMode: ExclusionMode.Ignore
        Image { anchors.fill: parent; source: "assets/arc-dark.png"; fillMode: Image.PreserveAspectCrop }
    }
    PanelWindow {
        anchors { top: true; left: true; right: true }
        implicitHeight: 28
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        Item { id: handle; x: 496; width: 32; height: 28 }
        PanelHost {
            id: card
            bar: hostBar; owner: hostBar; anchorItem: handle; open: true
            studio: ({panelGlass:65})
            contentWidth: 368; contentHeight: controls.implicitHeight
            padding: 12
            page: ControlCenter {
                id: controls
                anchors.fill: parent; quiet: true; ink: Commons.Color.popups.text
                onShelfChangedByUser: items=>{ shelf=items; console.log("SHELF",shelf.length,shelf[0]?.value==="Studio notes") }
                onActivityChanged: console.log("ACTIVITY",activity)
                onAudioPickerChanged: console.log("MIXER",audioPicker)
            }
        }
        Timer { running: true; interval: 600; onTriggered: console.log("PREVIEW",card.surface?.opaque,card.surface?.progress) }
    }
}
QML
XDG_RUNTIME_DIR="$HOME/r" WAYLAND_DISPLAY=wayland-2 HYPRLAND_INSTANCE_SIGNATURE="$instance" quickshell -p "$HOME/glass" --no-color >preview.log 2>&1 &
pid=$!
trap 'tail -25 preview.log' ERR
for i in {1..70}; do grep -q 'PREVIEW false 1' preview.log && break; sleep .08; done
grep -q 'PREVIEW false 1' preview.log
take_panel() {
    WAYLAND_DISPLAY=wayland-2 grim -g '282,6 460x570' "$1.png"
    if [[ -d "$project/docs/captures" ]]; then cp "$1.png" "$project/docs/captures/$1.png"; fi
}
pointer set 775 550
take_panel center-glass
pointer set 600 355
pointer press button1
pointer release button1
sleep .35
grep -q 'MIXER true' preview.log
pointer set 775 550
take_panel mixer-glass
WAYLAND_DISPLAY=wayland-2 wtype -s 100 -k Escape
sleep .35
grep -q 'MIXER false' preview.log
pointer set 568 61
pointer press button1
pointer release button1
sleep .45
grep -q 'ACTIVITY true' preview.log
printf 'Studio notes' | WAYLAND_DISPLAY=wayland-2 wl-copy
sleep .25
pointer set 540 252
pointer press button1
pointer release button1
sleep .25
grep -q 'SHELF 1 true' preview.log
pointer set 775 550
take_panel activity-glass
WAYLAND_DISPLAY=wayland-2 wtype -s 100 -k Escape
sleep .35
grep -q 'ACTIVITY false' preview.log
if grep -E 'ERROR scene:|WARN scene:|ReferenceError|TypeError|Binding loop' preview.log; then exit 1; fi
echo 'Glass Control Center opened Sound and returned on Escape.'
kill "$pid"; wait "$pid" || true
pid=""
trap - ERR
printf '#!/bin/sh\nexit 1\n' >bin/hyprctl
trap - ERR
