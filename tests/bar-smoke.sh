# shellcheck shell=bash
# Run the installed Bar with an isolated widget registry and virtual pointer.
[[ "$HOME" == /tmp/cove-dock.* && "$WAYLAND_DISPLAY" == wayland-1 && "$XDG_RUNTIME_DIR" == "$HOME/run" ]] || exit 1
export OMARCHY_PATH=/usr/share/omarchy
mkdir -p "$HOME/native/plugin"
ln -s "$OMARCHY_PATH"/shell/{Commons,Ui,services,plugins} "$HOME/native/"
cp -r ui icons assets i18n Cove.qml Studio.qml Devices.qml DeviceControls.qml SystemHub.qml desktop_settings.py StatusIcons.qml FileStack.qml Wallpapers.qml PanelHost.qml GlassPanel.qml BlurState.qml CaptureState.qml ControlCenter.qml "$HOME/native/plugin/"
# Omarchy launches bar commands through a login shell. Keep those commands
# on the stub path even when system profile scripts reset PATH.
cat > "$HOME/bin/bash" <<'STUB'
#!/bin/sh
if [ "$1" = -lc ]; then
    echo "$2" >> "$HOME/commands"
    exit 0
fi
exec /bin/bash "$@"
STUB
printf '#!/bin/sh\necho "#ffffff"\n' > "$HOME/bin/omarchy-bar-text-color"
printf '#!/bin/sh\necho "read $1" >> "$HOME/commands"\necho dwindle\n' > "$HOME/bin/omarchy-hyprland-workspace-layout-current"
chmod +x "$HOME/bin/"*
# Inject just the active monitor and dispatch sink in a temporary copy. The
# installed bar, including its draggable slots and background gesture, runs as-is.
sed -e 's/return screen ? Hyprland.monitorFor(screen) : Hyprland.focusedMonitor/return dummyMonitor/' \
    -e '/^  id: root$/a\  QtObject { id: dummyMonitor; property bool focused: true; property string name: "HEADLESS-1"; property var activeWorkspace: ({id:1}) }' \
    -e 's/Hyprland.dispatch(expression)/console.log("FOCUS",expression)/' \
    "$OMARCHY_PATH/shell/plugins/bar/widgets/Workspaces.qml" > "$HOME/native/plugin/TestWorkspaces.qml"
sed -i 's|file:///usr/share/omarchy/shell/plugins/bar/widgets/Workspaces.qml|TestWorkspaces.qml|' "$HOME/native/plugin/Cove.qml"
cat > "$HOME/native/shell.qml" <<'QML'
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "plugins/bar" as Native
import "services" as Services
import "plugin" as Cove

ShellRoot {
    id: lab
    property string fill: "none"
    IpcHandler {
        target: "lab"
        function style(name: string): void { lab.fill=name }
    }
    PanelWindow {
        anchors { left: true; right: true; top: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        Image { anchors.fill: parent; source: "plugin/assets/arc-dark.png"; fillMode: Image.PreserveAspectCrop }
    }
    Component { id: cove; Cove.Cove {} }
    Services.BarWidgetRegistry {
        id: registry
        Component.onCompleted: {
            register("vahid.cove",cove,{firstParty:false})
        }
    }
    Native.Bar {
        id: panel
        barWidgetRegistry: registry
        barConfig: ({position:"top",background:lab.fill,layout:{
            left:[{id:"vahid.cove",control:"workspaces"},{id:"vahid.cove"}],right:[],center:[]}})
    }
    Timer {
        interval: 850; running: true
        onTriggered: {
            console.log("BAR",JSON.stringify(panel.debugBarGeometry()))
            for (const target of panel.clickTargets) {
                if (target.modelData>0) target.pressed.connect(()=>console.log("PRESS",target.modelData))
            }
        }
    }
}
QML
mkfifo "$HOME/run/actions"; exec 3<>"$HOME/run/actions"
python3 -B tests/dock-pointer.py &
mousepid=$!
quickshell -p "$HOME/native" --no-color >"$HOME/log" 2>&1 &
pid=$!
trap 'tail -20 "$HOME/log"; cat "$HOME/commands" || true' ERR
sleep 1.4
kill -0 "$pid"
double_click() {
    echo "set $1 12" >&3; sleep .1
    for _ in 1 2; do
        echo 'press button1' >&3; sleep .04
        echo 'release button1' >&3; sleep .08
    done
    sleep .5
}
for fill in none glassy opaque; do
    qs ipc -p "$HOME/native" call lab style "$fill"
    sleep .4
    grim -g '0,0 400x26' "$HOME/$fill-before.png"
    double_click 18
    double_click 39
    grim -g '0,0 400x26' "$HOME/$fill-after.png"
    cmp "$HOME/$fill-before.png" "$HOME/$fill-after.png"
    if grep -q 'background cycle' "$HOME/commands"; then exit 1; fi
done
[[ $(grep -c '^omarchy-hyprland-workspace-layout-toggle$' "$HOME/commands") == 6 ]]
[[ $(grep -c 'FOCUS o.workspaces.focus(2,' "$HOME/log") == 6 ]]
before=$(grep -c '^read 1$' "$HOME/commands")
qs ipc -p "$HOME/native" call omarchy.workspaces refresh
sleep .25
[[ $(grep -c '^read 1$' "$HOME/commands") == $((before+1)) ]]
double_click 500
[[ $(grep -c '^omarchy-bar background cycle$' "$HOME/commands") == 1 ]]
if grep -E 'WARN scene:|ERROR scene:|TypeError|ReferenceError|Binding loop' "$HOME/log"; then exit 1; fi
if [[ ${1:-} == --capture ]]; then
    magick "$HOME"/{none,glassy,opaque}-after.png -append docs/captures/workspace-bar.png
fi
echo 'Rapid layout and workspace clicks preserved all three fills. Refresh and empty-bar double-click passed.'
exit 0
