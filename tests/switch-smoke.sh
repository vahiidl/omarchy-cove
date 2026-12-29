# shellcheck shell=bash
[[ "$HOME" == /tmp/cove-dock.* && "$XDG_RUNTIME_DIR" == "$HOME/run" && -S run/wayland-2 ]] || exit 1
export WAYLAND_DISPLAY=wayland-2 HYPRLAND_INSTANCE_SIGNATURE="$instance"
mkdir -p "$XDG_CONFIG_HOME/omarchy" "$XDG_STATE_HOME/omarchy/cove"
cp -r "$project/i18n" lab/
cp "$project"/{DesktopFiles,Dashboard,Stage,Switcher,PanelHost,GlassPanel,BlurState,CaptureState,ControlCenter,Apps,Overview,Widgets}.qml lab/
ln -s /usr/share/omarchy/shell/Commons/{Translations.qml,Plural.js,IpcRegistry.qml,ShellIpc.qml} lab/Commons/
printf 'pragma Singleton\nimport QtQuick\nQtObject { property string language: "en" }\n' > lab/Commons/I18n.qml
echo '{}' > "$XDG_CONFIG_HOME/omarchy/shell.json"
echo '{}' > "$XDG_STATE_HOME/omarchy/cove/settings.json"
cat >lab/shell.qml <<'QML'
import QtQuick
import Quickshell
ShellRoot {
    Switcher {
        id: service
        onSwitchingChanged: console.log("switch",Date.now(),switching)
    }
}
QML
trap 'tail -20 lab.log; tail -10 hypr.log' ERR
foot --app-id=zen-browser /usr/bin/sleep 35 >foot.log 2>&1 &
windowpid=$!
sleep .4
foot --app-id=folio /usr/bin/sleep 35 >second.log 2>&1 &
secondpid=$!
sleep .4
XDG_RUNTIME_DIR="$HOME/r" quickshell -p "$HOME/lab" --no-color >lab.log 2>&1 &
pid=$!
for i in {1..70}; do
    if /usr/bin/hyprctl globalshortcuts |grep -q 'cove:alt '; then break; fi
    sleep .05
done
sleep .35
test -z "$(/usr/bin/hyprctl configerrors | tr -d '[:space:]')"
python3 -B "$project/tests/switch-keys.py"
# Withhold the original release shortcut in the lab. Only paired
# notifications from the Alt press can complete a held selection now.
sed -i '/"Select Cove app"/,+1d' config.lua
/usr/bin/hyprctl reload config-only
sleep .35
test -z "$(/usr/bin/hyprctl configerrors | tr -d '[:space:]')"
/usr/bin/hyprctl -j binds | jq -e 'all(.description != "Select Cove app")'
python3 -B "$project/tests/switch-keys.py"
if grep -E 'ERROR scene:|WARN scene:|ReferenceError|TypeError' lab.log; then exit 1; fi
# Close the two clients before asking only the private compositor to exit.
kill "$pid" "$windowpid" "$secondpid"
wait "$pid" || true
wait "$windowpid" || true
wait "$secondpid" || true
pid= windowpid= secondpid=
sleep .25
[[ "$XDG_RUNTIME_DIR" == "$HOME/run" && -S "$HOME/run/hypr/$instance/.socket.sock" ]]
/usr/bin/hyprctl --instance "$instance" dispatch 'hl.dsp.exit()'
wait "$hypid"
hypid=
