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
ln -s "$PWD"/{ui,icons,assets,Wallpapers.qml,Studio.qml,Devices.qml,DeviceControls.qml,SystemHub.qml,manifest.json,cove.py,font_health.py,studio.py} "$out/lab/plugin/"
if [[ ${COVE_TEST_NATIVE:-0} == 1 ]]; then
    ln -s "$PWD/dist/native/vahid.cove/cove-native" "$out/lab/plugin/"
    unlink "$out/lab/plugin/ui"
    ln -s "$PWD/dist/native/vahid.cove/ui" "$out/lab/plugin/"
fi
# Use representative computer and network data, never personal device names.
sed -e "s|^ROOT = .*|ROOT = Path('$PWD')|" -e 's/if section==7: return.*/if section==7: return {"computer":[{"value":v} for v in ("Desktop","Omarchy","Linux","8-core processor","16 GiB")]}/' \
    -e 's/if section==29:/if section==29: return {"wired":[]}\n    if False:/' settings_data.py > "$out/lab/plugin/settings_data.py"
sed -e 's/platform.node()/"Studio"/g' desktop_settings.py > "$out/lab/plugin/desktop_settings.py"
printf "#!/bin/sh\nexit 1\n" > "$HOME/bin/nmcli"
cat > "$HOME/bin/omarchy-dns" <<'STUB'
#!/bin/sh
if [ "$#" -gt 0 ]; then
    sleep .15
    echo "$1" > "$HOME/dns"
else
    cat "$HOME/dns" 2>/dev/null || echo DHCP
fi
STUB
cat > "$HOME/bin/omarchy-network-wifi" <<'STUB'
#!/bin/sh
case "$1" in
    status) printf '{"available":true,"radio":"%s"}\n' "$(cat "$HOME/radio" 2>/dev/null || echo off)" ;;
    on|off) echo "$1" > "$HOME/radio" ;;
    list) echo '[]' ;;
    *) exit 1 ;;
esac
STUB
chmod +x "$HOME/bin/nmcli" "$HOME/bin/omarchy-dns" "$HOME/bin/omarchy-network-wifi"
cat > "$out/lab/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "plugin" as Cove
import "plugin/ui" as Ui
ShellRoot {
    FloatingWindow {
        id: lab
        implicitWidth: 752
        implicitHeight: 720
        Ui.SystemPanel {
            id: settingsPanel
            anchors.fill: parent
            property var devices
            prefs.devicePage: Component {
                Cove.Devices {
                    prefs: settingsPanel.prefs
                    section: settingsPanel.route
                    onNavigate: id=>settingsPanel.visit(id)
                    Component.onCompleted: settingsPanel.devices=this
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
        function descendant(item,name) {
            if (item.objectName===name) return item
            for (const child of item.children) {
                const match=descendant(child,name)
                if (match) return match
            }
            return null
        }
        function exercise() {
            for (const owner of [7,33,17,39,0,1,2,6,9,12,15]) {
                settingsPanel.visit(owner)
                const headers=[]
                function collect(item) {
                    if (/^detail[0-9]+$/.test(item.objectName)) headers.push(item)
                    for (const c of item.children) collect(c)
                }
                collect(settingsPanel.devices)
                if (!headers.length) throw Error("No details for "+owner)
                const ids=headers.map(h=>Number(h.objectName.slice(6)))
                for (const topic of ids) {
                    const before=settingsPanel.index
                    descendant(settingsPanel.devices,"detail"+topic).click()
                    if (!descendant(settingsPanel.devices,"detailBody"+topic)?.active || settingsPanel.route!==topic ||
                        settingsPanel.index!==Math.min(47,before+1) || settingsPanel.section!==owner ||
                        descendant(settingsPanel,"pageTitle").text!==settingsPanel.sections[topic] ||
                        descendant(settingsPanel.devices,"detail"+topic)?.visible)
                        throw Error("Detail did not replace parent "+topic)
                    descendant(settingsPanel,"history0").click()
                    if (settingsPanel.route!==owner || settingsPanel.dirty || !descendant(settingsPanel.devices,"detail"+topic)?.visible)
                        throw Error("Back did not restore parent "+topic)
                }
            }
        }
        Timer {
            property int step: 0
            property int menuSample: 0
            property int selection: 0
            property int scrollCheck: 0
            property int aboutCheck: 0
            property real previousOffset: 0
            readonly property var presets: [0,4,3,2,1,5]
            readonly property var cases: [
                [3,"library"],[2,"controls"],[1,"dock-settings"],[7,"general"],
                [46,"studio0"],[47,"studio1"],[48,"studio2"],[49,"studio3"],[50,"studio4"],[51,"studio5"],[52,"studio6"],
                [56,"diagnostics"],[19,"monitor"],[22,"defaults"],[53,"profiles"],[37,"recovery"],
                [33,"apps"],[17,"support"],[39,"privacy"],[29,"network"],[7,"general-dark"],[22,"compact"]]
            interval: 550
            running: true
            repeat: true
            onTriggered: {
                if (!step && !settingsPanel.loadedLibrary) return
                if (!step && selection<=presets.length) {
                    stop()
                    settingsPanel.grabToImage(result=>{
                        result.saveToFile(selection ? "selected"+presets[selection-1]+".png" : "initial.png")
                        if (selection<presets.length) {
                            const id=presets[selection]
                            lab.descendant(settingsPanel,"wall"+id).click()
                            if (settingsPanel.prefs.wallpaper!==id) throw Error("Selection failed "+id)
                        }
                        selection++
                        restart()
                    })
                    return
                }
                if (step===1 && scrollCheck<3) {
                    const viewport=lab.descendant(settingsPanel,"viewport")
                    if (scrollCheck===0) {
                        viewport.contentY=viewport.contentHeight-viewport.height
                        previousOffset=viewport.contentY
                        if (previousOffset<50) throw Error("Menu Bar fixture too short")
                        lab.descendant(settingsPanel.devices,"detail51").click()
                    } else if (scrollCheck===1) {
                        if (viewport.contentY!==0 || settingsPanel.route!==51) throw Error("Detail opened scrolled")
                        lab.descendant(settingsPanel,"history0").click()
                    } else {
                        if (Math.abs(viewport.contentY-previousOffset)>1 || settingsPanel.route!==2)
                            throw Error("Lost scroll position "+viewport.contentY+" vs "+previousOffset)
                        const button=lab.descendant(settingsPanel.devices,"detail51")
                        if (button.visualFocus) throw Error("Pointer Back left a focus outline")
                        viewport.contentY=0
                    }
                    scrollCheck++
                    return
                }
                if (step===20 && aboutCheck<2) {
                    if (!aboutCheck) lab.descendant(settingsPanel.devices,"detail26").click()
                    else lab.descendant(settingsPanel,"history0").click()
                    aboutCheck++
                    return
                }
                if (step===20) {
                    const link=lab.descendant(settingsPanel.devices,"detail26")
                    if (!link?.visible || link.visualFocus || settingsPanel.route!==7)
                        throw Error("Unexpected About outline after returning to General")
                }
                if (step===cases.length) {
                    lab.exercise()
                    settingsPanel.visit(29)
                    step++
                    return
                }
                if (step===cases.length+1) {
                    const picker=lab.descendant(settingsPanel.devices,"choice-dns")
                    if (!picker) return
                    if (menuSample<4) {
                        if (menuSample%2===0) {
                            settingsPanel.prefs.appearance=menuSample===0 ? 1 : 0
                            picker.popup.open()
                            menuSample++
                        } else {
                            if (!picker.popup.opened || !picker.popup.contentItem.itemAtIndex(3)) throw Error("Missing DNS choices")
                            stop()
                            picker.popup.contentItem.grabToImage(result=>{
                                result.saveToFile(menuSample===1 ? "dns-dark.png" : "dns-light.png")
                                picker.popup.close()
                                menuSample++
                                restart()
                            })
                        }
                        return
                    }
                    picker.activated(picker.model.indexOf("Google"))
                    lab.descendant(settingsPanel.devices,"confirmNative").click()
                    if (!settingsPanel.writing) throw Error("Native write was not protected")
                    settingsPanel.visit(1)
                    settingsPanel.moveHistory(-1)
                    if (settingsPanel.history[settingsPanel.index]!==29) throw Error("Navigated during native write")
                    step++
                    return
                }
                if (step===cases.length+2) {
                    if (settingsPanel.writing) return
                    if (lab.descendant(settingsPanel.devices,"choice-dns").selected!=="Google") throw Error("Missing readback")
                    settingsPanel.visit(10)
                    step++
                    return
                }
                if (step===cases.length+3 || step===cases.length+4) {
                    const power=lab.descendant(settingsPanel.devices,"devicePower")
                    const expected=step===cases.length+4
                    if (!power?.enabled || power.checked!==expected) return
                    power.click()
                    step++
                    return
                }
                if (step===cases.length+5) {
                    if (settingsPanel.writing) return
                    settingsPanel.prefs.dockSize=.87
                    settingsPanel.Window.window.close()
                    step++
                    return
                }
                if (step===cases.length+6) {
                    if (!lab.visible || !settingsPanel.dirty || !settingsPanel.discarding) throw Error("Close lost the draft")
                    console.log("Settings interaction checks complete")
                    Qt.quit()
                    return
                }
                if (settingsPanel.dirty || settingsPanel.prefs.wallpaper !== 5) throw Error("Unexpected draft")
                const [id,file]=cases[step]
                if (id>=46 || [19,22,37].includes(id)) {
                    const body=lab.descendant(settingsPanel.devices,"detailBody"+id)
                    if (settingsPanel.route!==id || !body?.active || body.height<30)
                        throw Error("Missing detail "+id)
                    const y=body.mapToItem(settingsPanel,0,0).y
                    if (y<47 || y>72) throw Error("Unexpected detail position "+id+" "+y)
                }
                stop()
                settingsPanel.grabToImage(result=>{
                    result.saveToFile(file+".png")
                    if (!step || step===19) settingsPanel.load(Object.assign({},settingsPanel.initialValues,{appearance:step ? 1 : 0}))
                    if (step===20) settingsPanel.Window.window.width=455
                    if (step+1<cases.length) settingsPanel.visit(cases[step+1][0])
                    step++
                    restart()
                })
            }
        }
    }
}
QML
(
    cd "$out"
    timeout 55 quickshell -p "$out/lab" --no-color >lab.log 2>&1 || { cat lab.log; exit 1; }
    [[ $(cat "$HOME/dns") == Google && $(cat "$HOME/radio") == off ]]
    grep -q 'Settings interaction checks complete' lab.log
    if grep -v "ERROR quickshell.service.pipewire.loop: Failed to connect pipewire context" lab.log | grep -E 'TypeError|ReferenceError|Error: |WARN scene:|ERROR' || [[ ! -s general.png || ! -s compact.png || ! -s monitor.png || ! -s defaults.png || ! -s studio6.png || ! -s diagnostics.png || ! -s library.png || ! -s controls.png || ! -s dock-settings.png ]]; then
        cat lab.log
        exit 1
    fi
)
