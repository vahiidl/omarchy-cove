# Sourced only inside the disposable dock-smoke.sh sandbox.
[[ "$HOME" == /tmp/cove-dock.* && "$WAYLAND_DISPLAY" == wayland-1 && "$XDG_RUNTIME_DIR" == "$HOME/run" ]] || exit 1
export OMARCHY_PATH=/usr/share/omarchy
mkdir -p "$HOME/native" "$XDG_STATE_HOME/omarchy/current/theme"
ln -s "$OMARCHY_PATH"/shell/{Commons,Ui,services,plugins} "$HOME/native/"
cp "$HOME/bin/omarchy-shell" "$HOME/bin/omarchy-menu-keybindings"
cat > "$HOME/native/shell.qml" <<'QML'
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons as Commons
import "plugins/menu" as Native
ShellRoot {
    PanelWindow {
        anchors { left: true; top: true; right: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        Image { anchors.fill: parent; source: "wall.png"; fillMode: Image.PreserveAspectCrop }
    }
    Component.onCompleted: Commons.Style.applyRoundingOption({int:15})
    Native.Menu { id: menu }
    Timer { running: true; interval: 450; onTriggered: menu.open('{"menu":"root"}') }
    Timer { running: true; interval: 1000; onTriggered: console.log("NATIVE MENU",menu.opened,menu.selectedBackground,menu.selectedText) }
}
QML
for mode in light dark; do
    cp "assets/arc-$mode.png" "$HOME/native/wall.png"
    cp themes/cove-"$mode"/*.toml "$XDG_STATE_HOME/omarchy/current/theme/"
    quickshell -p "$HOME/native" --no-color >"$HOME/log" 2>&1 &
    pid=$!
    sleep 1.65
    if ! kill -0 "$pid"; then cat "$HOME/log"; exit 1; fi
    grim "$HOME/menu-$mode.png"
    kill "$pid"; wait "$pid" || true
    if ! grep 'NATIVE MENU true' "$HOME/log"; then cat "$HOME/log"; exit 1; fi
    if [[ ${1:-} == --capture ]]; then cp "$HOME/menu-$mode.png" docs/captures/native-"$mode".png; fi
done
exit 0
