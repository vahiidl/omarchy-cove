# shellcheck shell=bash
[[ "$HOME" == /tmp/cove-dock.* && "$WAYLAND_DISPLAY" == wayland-1 && "$XDG_RUNTIME_DIR" == "$HOME/run" ]] || exit 1
cp -r i18n "$HOME/lab/"
ln -s /usr/share/omarchy/shell/Commons/{Translations.qml,Plural.js} "$HOME/lab/Commons/"
printf 'pragma Singleton\nimport QtQuick\nQtObject { property string language: "nl" }\n' > "$HOME/lab/Commons/I18n.qml"
cp DesktopFiles.qml Dashboard.qml Stage.qml Switcher.qml PanelHost.qml GlassPanel.qml BlurState.qml CaptureState.qml ControlCenter.qml Apps.qml Overview.qml Widgets.qml settings_data.py "$HOME/lab/"
ln -s /usr/share/omarchy/shell/Commons/{IpcRegistry,ShellIpc}.qml "$HOME/lab/Commons/"
sed -i 's/QtObject {/QtObject { property string fontFamily: "Test";/' "$HOME/lab/Commons/Style.qml"
mkdir -p "$HOME/Desktop"
echo "Sample text" > "$HOME/Desktop/Notes.txt"
cp assets/arc-light.png "$HOME/Desktop/Arc.png"
cp "$HOME/bin/omarchy-shell" "$HOME/bin/xdg-user-dir"
cp "$HOME/bin/omarchy-shell" "$HOME/bin/omarchy-weather-status"
for command in omarchy-network-wifi omarchy-brightness-display omarchy-capture-screenrecording omarchy-reminder omarchy-menu; do cp "$HOME/bin/omarchy-shell" "$HOME/bin/$command"; done
cp "$HOME/bin/omarchy-shell" "$HOME/bin/xdg-terminal-exec"
cp "$HOME/bin/omarchy-shell" "$HOME/bin/omarchy-cmd-default-browser"
echo '{"bar":{"layout":{"left":[{"id":"vahid.cove"}]}},"disabledPlugins":["omarchy.dock"],"dock":{"pinned":["folio","omacalc","omawrite","zen-browser"]}}' > "$XDG_CONFIG_HOME/omarchy/shell.json"
echo '{"noticeHistory":true,"studio":{"desktopFiles":true,"clockWidget":true,"agenda":true,"resources":true,"batteryWidget":true,"stage":true},"hotCorner":true,"desktopWidgets":true,"dockFiles":true,"iconStyle":1}' > "$XDG_STATE_HOME/omarchy/cove/settings.json"
mkdir -p "$XDG_STATE_HOME/omarchy/notifications"
cat > "$XDG_STATE_HOME/omarchy/notifications/live.json" <<'JSON'
[{"app":"omarchy-action","key":"a","urgency":2,"summary":"Process crashed: node","execArgv":"[\"omarchy-agent-crash\",\"451\"]","ts":10},
 {"app":"omarchy-action","key":"b","urgency":2,"summary":"Process crashed: node","execArgv":"[\"omarchy-agent-crash\",\"452\"]","ts":11},
 {"app":"Mail","key":"c","urgency":2,"summary":"Inbox","ts":12}]
JSON
printf '#!/bin/sh\necho "$*" >> "$HOME/requests"\n' > "$HOME/bin/omarchy-shell"
cat > "$HOME/lab/shell.qml" <<'QML'
import QtQuick
import qs.Commons as Commons
import Quickshell
import Quickshell.Wayland
ShellRoot {
    PanelWindow {
        anchors { left: true; top: true; right: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        Image { anchors.fill: parent; source: "assets/arc-dark.png"; fillMode: Image.PreserveAspectCrop }
    }

    Switcher { id: service }
    FloatingWindow {
        id: window
        visible: false
        implicitWidth: 398; implicitHeight: 610; color: "#292930"
        ControlCenter {
            id: cc; x: 15; y: 12; width: 368; quiet: false; ink: "white"
            placements: ({wifi:true,bluetooth:true,battery:true})
        }
    }
    Timer {
        property int tick: 0
        interval: 1200
        repeat: true; running: true
        onTriggered: {
            console.log("FRAME",++tick)
            if (tick===1) {
                console.log("FONT",Commons.Style.fontFamily)
                console.log("LANGUAGE",service.translated("Open Trash"))
                Commons.I18n.language="de"
            }
            if (tick===2) console.log("LANGUAGE",service.translated("Open Trash"))
            if (tick===2) service.toggleApps()
            if (tick===3) service.showOverview("")
            if (tick===4) { service.overview=false; window.visible=true }
            if (tick===5) {
                cc.editing=true
                console.log("SAMPLES",service.dashboard.memory.length>1,service.dashboard.nativeSampling)
            }
            if (tick===6) {
                service.apps=[{id:"sample",name:"Sample",icon:"",windows:[]}]
                service.current=0
                service.step(1)
                console.log("SWITCH",service.switching)
            }
            if (tick===9) {
                console.log("EXPIRED",!service.switching && service.current===-1 && !service.apps.length)
                service.commit()
                Qt.quit()
            }
        }
    }
}
QML
quickshell -p "$HOME/lab" --no-color >"$HOME/log" 2>&1 &
pid=$!
capture_frame() {
    for attempt in {1..100}; do
        if ! kill -0 "$pid"; then cat "$HOME/log"; exit 1; fi
        if grep -q "FRAME $1" "$HOME/log"; then
            sleep .42
            grim "$HOME/$2.png"
            return
        fi
        sleep .08
    done
    cat "$HOME/log"; exit 1
}
capture_frame 1 desktop
capture_frame 2 apps
capture_frame 3 overview
capture_frame 4 control
capture_frame 5 edit
wait "$pid"
grep -q "FONT Test" "$HOME/log"
grep -q "SWITCH true" "$HOME/log"
grep -q "EXPIRED true" "$HOME/log"
grep -q "SAMPLES true $([[ ${COVE_TEST_NATIVE:-0} == 1 ]] && echo true || echo false)" "$HOME/log"
[[ $(grep '^notifications dismiss' "$HOME/requests") == "notifications dismiss Process crashed: node" ]]
grep -q "LANGUAGE Open prullenmand" "$HOME/log"
grep -q "LANGUAGE Papierkorb öffnen" "$HOME/log"
if grep -E "WARN scene:|ERROR scene:|TypeError|ReferenceError|Unable to assign|Binding loop" "$HOME/log"; then exit 1; fi
if [[ ${1:-} == --capture ]]; then
    for name in desktop apps overview control edit; do cp "$HOME/$name.png" "$PWD/docs/captures/service-$name.png"; done
fi
echo 'Service, Apps, overview and widgets loaded'
exit 0
