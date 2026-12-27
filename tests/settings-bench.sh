#!/usr/bin/env bash
# Compare synchronous QML navigation and time to the next offscreen frame.
set -euo pipefail
cd "$(dirname "$0")/.."
tree=$(realpath "${1:-$PWD}")
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export HOME=$work XDG_RUNTIME_DIR=$work/run QT_QPA_PLATFORM=offscreen
export QT_QUICK_BACKEND=software QT_QPA_PLATFORMTHEME= QT_STYLE_OVERRIDE=
export OMARCHY_PATH=/usr/share/omarchy DBUS_SYSTEM_BUS_ADDRESS=unix:path=$work/no-system-bus
unset DISPLAY WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE DBUS_SESSION_BUS_ADDRESS
unset XDG_CONFIG_HOME XDG_STATE_HOME XDG_CACHE_HOME XDG_DATA_HOME
mkdir -m 700 "$work"/{run,bin,Commons,plugin}
for cmd in omarchy-shell hyprctl; do
    printf '#!/bin/sh\nexit 1\n' > "$work/bin/$cmd"
    chmod +x "$work/bin/$cmd"
done
export PATH="$work/bin:$PATH"
ln -s /usr/share/omarchy/shell/Commons/WatchedFile.qml "$work/Commons/"
ln -s "$tree"/{ui,icons,assets,Studio.qml,Devices.qml,DeviceControls.qml,SystemHub.qml,manifest.json} "$work/plugin/"
echo 'print("{}")' > "$work/plugin/settings_data.py"
cat > "$work/plugin/desktop_settings.py" <<'PYTHON'
import json
print(json.dumps({"page":"hardware","rows":[{"title":"CPU","value":"Example"}]}))
PYTHON
cat > "$work/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "plugin" as Cove
import "plugin/ui" as Ui
ShellRoot {
    FloatingWindow {
        implicitWidth: 752; implicitHeight: 720
        Ui.SystemPanel {
            id: panel; anchors.fill: parent
            prefs.motion: 150
            prefs.devicePage: Component {
                Cove.Devices {
                    prefs: panel.prefs
                    section: panel.route
                    onNavigate: id=>panel.visit(id)
                }
            }
            Component.onCompleted: {
                load({wallpaper:5,appearance:0,compactStatus:true,wifi:true,tracking:0,scroll:1,padScroll:0.4})
                prefs.trayItems=[{id:"Steam"},{id:"Orca"}]
            }
        }
        Connections {
            target: panel.Window.window
            function onFrameSwapped() {
                if (loop.pending) {
                    loop.samples.push([loop.route,loop.sync,Date.now()-loop.pending])
                    loop.pending=0
                }
            }
        }
        Timer {
            id: loop
            property int step: 0
            property int route: 0
            property double pending: 0
            property int sync: 0
            property var samples: []
            readonly property var path: [7,26,-1,1,2,0]
            interval: 192; repeat: true; running: true
            onTriggered: {
                if (pending) return
                if (step===path.length*25) {
                    console.log("SAMPLES",JSON.stringify(samples))
                    Qt.quit()
                    return
                }
                route=path[step++%path.length]
                pending=Date.now()
                if (route<0) panel.moveHistory(-1)
                else panel.visit(route)
                sync=Date.now()-pending
            }
        }
    }
}
QML
timeout 55 quickshell -p "$work" --no-color >"$work/log" 2>&1 || { tail "$work/log"; exit 1; }
python3 - "$work/log" <<'PY'
import sys,json,statistics
lines=open(sys.argv[1]).read().splitlines()
assert not any("WARN scene:" in line or "TypeError" in line for line in lines),[line[:160] for line in lines if "WARN scene:" in line or "TypeError" in line][:5]
rows=json.loads(next(l.split("SAMPLES ")[1] for l in lines if "SAMPLES " in l))[30:]
print("20 warm visits per page. Median / p95 in ms, offscreen software renderer.")
for route,label in zip([7,26,-1,1,2,0],["General","About","Back","Dock","Menu Bar","Appearance"]):
    values=[row for row in rows if row[0]==route]
    assert len(values)==20
    def stats(i):
        seq=sorted(row[i] for row in values)
        return f"{statistics.median(seq):g} / {seq[18]}"
    print(f"{label:12} navigation {stats(1):10} next frame {stats(2)}")
PY
