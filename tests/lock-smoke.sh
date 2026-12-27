# shellcheck shell=bash
[[ "$HOME" == /tmp/cove-dock.* && "$WAYLAND_DISPLAY" == wayland-1 && "$XDG_RUNTIME_DIR" == "$HOME/run" ]] || exit 1
export OMARCHY_PATH=/usr/share/omarchy
theme="$XDG_STATE_HOME/omarchy/current/theme"
mkdir -p "$HOME/native" "$theme" dist
ln -s "$OMARCHY_PATH"/shell/{Commons,Ui,services,plugins} "$HOME/native/"
# Only render the view inside the test compositor. Never load the lock service.
cat > "$HOME/native/shell.qml" <<'QML'
import QtQuick
import Quickshell
import qs.Commons as Commons
import "plugins/lock" as Native
ShellRoot {
    PanelWindow {
        anchors { left: true; right: true; top: true; bottom: true }
        Native.LockView {
            id: view
            anchors.fill: parent
            Component.onCompleted: Commons.Style.cornerRadius = 15 // Cove default in the fake compositor
            inputEnabled: false
            backgroundPath: Quickshell.env("HOME")+"/arc.png"
            fingerprintConfigured: true
            Timer {
                interval: 800; running: true
                onTriggered: console.log("PALETTE", Commons.Color.lock.text, view.inputBorderSpec.gradient.enabled)
            }
        }
    }
}
QML
trap 'tail -20 "$HOME/log"' ERR
for mode in light dark; do
    cp themes/cove-"$mode"/*.toml "$theme/"
    cp "assets/arc-$mode.png" "$HOME/arc.png"
    quickshell -p "$HOME/native" --no-color >"$HOME/log" 2>&1 &
    pid=$!
    for _ in {1..70}; do grep -q PALETTE "$HOME/log" && break; sleep .05; done
    color=$(awk -F'"' '/^text =/{print $2; exit}' "$theme/shell.toml")
    grep "PALETTE $color true" "$HOME/log"
    grim "dist/lock-$mode.png"
    kill "$pid"
    wait "$pid" || true
    pid=
    clip=$(omarchy-theme-bg-boot-intro --resolve-only "$PWD/assets/arc-$mode.png")
    [[ $clip == "$PWD/assets/intros/arc-$mode.mp4" ]]
    mkdir -p "$XDG_STATE_HOME/omarchy/toggles"
    touch "$XDG_STATE_HOME/omarchy/toggles/background-intros-off"
    [[ -z $(omarchy-theme-bg-boot-intro --resolve-enabled "$PWD/assets/arc-$mode.png") ]]
    unlink "$XDG_STATE_HOME/omarchy/toggles/background-intros-off"
    ffprobe -v error -show_streams -of json "$clip" | jq -e '.streams | length == 1 and .[0].codec_type=="video" and .[0].r_frame_rate=="60/1" and .[0].nb_frames=="144"'
done
exit 0
