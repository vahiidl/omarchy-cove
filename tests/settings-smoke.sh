#!/usr/bin/env bash
# Called only from check.sh with a disposable HOME and fake shell.
set -euo pipefail
out=$1
[[ $QT_QPA_PLATFORM == offscreen && $(command -v omarchy-shell) == "$HOME/bin/omarchy-shell" ]]
for c in omarchy-default-browser omarchy-default-agent omarchy-default-editor omarchy-default-terminal omarchy-default-dictation xdg-mime; do printf "#!/bin/sh\necho sample\n" >"$HOME/bin/$c"; chmod +x "$HOME/bin/$c"; done
mkdir -p "$HOME/.local/state/omarchy/current" "$HOME/.config/omarchy/backgrounds" "$out/lab"
ln -s "$PWD/assets/arc-dark.png" "$HOME/.local/state/omarchy/current/background"
for name in lake coast gold; do
    cp "assets/$name.png" "$HOME/.config/omarchy/backgrounds/Example $name.png"
done
mkdir "$out/lab/plugin" "$out/lab/Commons"
ln -s /usr/share/omarchy/shell/Commons/WatchedFile.qml "$out/lab/Commons/"
ln -s "$PWD"/{ui,icons,assets,Wallpapers.qml,Studio.qml,Devices.qml,SystemHub.qml,desktop_settings.py,manifest.json,cove.py,font_health.py,studio.py,settings_data.py} "$out/lab/plugin/"
cat > "$out/lab/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "plugin" as Cove
import "plugin/ui" as Ui
ShellRoot {
    FloatingWindow {
        implicitWidth: 752
        implicitHeight: 720
        Ui.SystemPanel {
            id: settingsPanel
            anchors.fill: parent
            property var studioPage
            prefs.devicePage: Component {
                Cove.Devices {
                    prefs: settingsPanel.prefs
                    section: settingsPanel.history[settingsPanel.index]
                    onStudioReady: view=>settingsPanel.studioPage=view
                }
            }
            property bool loadedLibrary: false
            prefs.libraryPage: Component {
                Cove.Wallpapers {
                    panel: settingsPanel
                    onRowsChanged: settingsPanel.loadedLibrary = rows.some(row=>row.name === "Example lake")
                }
            }
            Component.onCompleted: {
                load({wallpaper:5,appearance:1,compactStatus:true,wifi:true,tracking:0,scroll:1,padScroll:0.4})
                prefs.trayItems=[{id:"Steam"},{id:"Orca"}]
                prefs.menuWidgets=["w:omarchy.weather:1","w:omarchy.agents:1"]
                visit(3)
            }
        }
        Timer {
            property int step: 0
            interval: 800
            running: true
            repeat: true
            onTriggered: {
                if (step === 0) {
                    if (!settingsPanel.loadedLibrary) return
                    if (settingsPanel.dirty || settingsPanel.prefs.wallpaper !== 5) throw Error("Follow Appearance lost")
                    settingsPanel.grabToImage(result=>result.saveToFile("library.png"))
                } else if (step === 1) {
                    settingsPanel.load(Object.assign({},settingsPanel.initialValues,{appearance:0}))
                    settingsPanel.visit(2)
                } else if (step === 2) {
                    settingsPanel.grabToImage(result=>result.saveToFile("controls.png"))
                } else if (step === 3) {
                    settingsPanel.visit(1)
                } else if (step === 4) {
                    settingsPanel.grabToImage(result=>result.saveToFile("dock-settings.png"))
                } else if (step === 5) settingsPanel.visit(16)
                else if (step>=6 && step<=12) {
                    if (!settingsPanel.studioPage) throw Error("No customization page")
                    const index=step-6
                    settingsPanel.studioPage.tab=index
                    Qt.callLater(()=>settingsPanel.grabToImage(result=>result.saveToFile("studio"+index+".png")))
                } else if (step===13) settingsPanel.visit(17)
                else if (step===14) settingsPanel.grabToImage(result=>result.saveToFile("diagnostics.png"))
                else if (step===15) settingsPanel.visit(41)
                else if (step===16) settingsPanel.grabToImage(result=>result.saveToFile("directory.png"))
                else if (step===17) settingsPanel.visit(19)
                else if (step===18) settingsPanel.grabToImage(result=>result.saveToFile("monitor.png"))
                else if (step===19) settingsPanel.visit(22)
                else if (step===20) settingsPanel.grabToImage(result=>result.saveToFile("defaults.png"))
                else Qt.quit()
                step++
            }
        }
    }
}
QML
(
    cd "$out"
    timeout 28 quickshell -p "$out/lab" --no-color >lab.log 2>&1 || { cat lab.log; exit 1; }
    if grep -v "ERROR quickshell.service.pipewire.loop: Failed to connect pipewire context" lab.log | grep -E 'TypeError|ReferenceError|Error: |WARN scene:|ERROR' || [[ ! -s directory.png || ! -s monitor.png || ! -s defaults.png || ! -s studio6.png || ! -s diagnostics.png || ! -s library.png || ! -s controls.png || ! -s dock-settings.png ]]; then
        cat lab.log
        exit 1
    fi
)
