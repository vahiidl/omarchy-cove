#!/usr/bin/env bash
# Time from loading an actual SystemHub to a populated offscreen frame.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export HOME=$work XDG_RUNTIME_DIR=$work/run QT_QPA_PLATFORM=offscreen
export QT_QUICK_BACKEND=software QT_QPA_PLATFORMTHEME= QT_STYLE_OVERRIDE=
export OMARCHY_PATH=/usr/share/omarchy DBUS_SYSTEM_BUS_ADDRESS=unix:path=$work/no-system-bus
unset DISPLAY WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE DBUS_SESSION_BUS_ADDRESS
unset XDG_CONFIG_HOME XDG_STATE_HOME XDG_CACHE_HOME XDG_DATA_HOME
mkdir -m 700 "$work"/{run,bin}
for cmd in omarchy-shell omarchy hyprctl; do
    printf '#!/bin/sh\nexit 1\n' > "$work/bin/$cmd"
    chmod +x "$work/bin/$cmd"
done
export PATH="$work/bin:$PATH"
for mode in python blood; do
    tree=$PWD
    if [[ $mode == blood ]]; then tree=$PWD/dist/native/vahid.cove; fi
    dir=$work/$mode
    mkdir -p "$dir/plugin"
    ln -s "$tree"/{ui,SystemHub.qml,manifest.json,desktop_settings.py,font_health.py} "$dir/plugin/"
    if [[ $mode == blood ]]; then
        test -x "$tree/cove-native"
        grep -q 'useBlood = true' "$tree/ui/Backend.js"
        ln -s "$tree/cove-native" "$dir/plugin/"
    fi
    cat > "$dir/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "plugin" as Cove
import "plugin/ui" as Ui
ShellRoot {
    FloatingWindow {
        id: window
        implicitWidth: 480; implicitHeight: 640
        Ui.Preferences { id: config }
        Loader {
            id: view
            width: parent.width; active: false
            sourceComponent: Cove.SystemHub {
                prefs: config
                section: tick.page
                pending: false
                onRecordsChanged: if (records.length) tick.ready = true
            }
        }
        Timer {
            id: tick
            property int page: 26
            property double began: 0
            property bool ready: false
            property var times: []
            interval: 35; running: true
            onTriggered: {
                if (times.length === 46) {
                    console.log("DATA",JSON.stringify(times))
                    Qt.quit()
                    return
                }
                ready=false
                page=times.length%2 ? 19 : 26
                began=Date.now()
                view.active=true
            }
        }
        Connections {
            target: view.Window.window
            function onFrameSwapped() {
                if (!tick.ready) return
                tick.ready=false
                tick.times.push(Date.now()-tick.began)
                Qt.callLater(()=>{view.active=false;tick.restart()})
            }
        }
    }
}
QML
    timeout 25 quickshell -p "$dir" --no-color >"$dir/log" 2>&1 || { tail -15 "$dir/log"; exit 1; }
    if grep -E 'TypeError|ReferenceError|WARN scene:|ERROR|Unable to assign' "$dir/log"; then exit 1; fi
    python3 - "$mode" "$dir/log" <<'PY'
import sys,json,statistics
rows=json.loads(next(l.split("DATA ")[1] for l in open(sys.argv[2]) if "DATA " in l))[6:]
for i,label in enumerate(["About","Activity Monitor"]):
    seq=sorted(rows[i::2])
    assert len(seq)==20
    print(sys.argv[1],label,"median",statistics.median(seq),"p95",seq[18],"ms")
PY
done
