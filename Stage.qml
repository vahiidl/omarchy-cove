pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "ui" as Ui
import "ui/WindowModel.js" as Windows

PanelWindow {
    id: rail
    required property var host
    required property var modelData
    screen: modelData
    readonly property int workspace: Hyprland.monitorFor(screen)?.activeWorkspace?.id || 1
    readonly property var stages: {
        const grouped=new Map()
        for (const t of Hyprland.toplevels.values) {
            if (!Windows.visible(t,workspace,false)) continue
            if (t.activated && t.lastIpcObject?.fullscreen) return []
            const app=host.appKey(t)
            const named=host.studio.groups?.[app]
            const key=named ? "group:"+named : "app:"+app
            const entry=DesktopEntries.byId(app)
            if (!grouped.has(key)) grouped.set(key,{name:named || entry?.name || app,windows:[],icon:host.coveIcon(entry?.icon || app,app)})
            grouped.get(key).windows.push(t)
        }
        const groups=Array.from(grouped.values())
        const history=host.history
        for (const group of groups) group.windows=Windows.byRecency(group.windows,history)
        return groups
    }
    visible: stages.length>0 && !host.locked
    anchors { left: true }
    exclusiveZone: 0
    implicitWidth: 102; implicitHeight: Math.min(screen.height-160,stages.length*90)
    color: "transparent"
    WlrLayershell.namespace: "cove-stage"
    WlrLayershell.layer: WlrLayer.Top
    ListView {
        anchors.fill: parent; clip: true; model: rail.stages; spacing: 6
        delegate: Ui.CoveButton {
            id: group
            required property var modelData
            width: 98; height: 84; radius: 16
            fill: Qt.alpha(modelData.windows.some(w=>w.activated) ? "#226deb" : "#2a2e3b",rail.host.studio.solid || rail.host.studio.contrast || !rail.host.blurAvailable ? 1 : .78)
            Accessible.name: modelData.name+" ("+modelData.windows.length+")"
            Accessible.description: qsTr("Raise group. Right-click to cycle windows.")
            contentItem: Item {
                ScreencopyView {
                    id: shot; anchors.horizontalCenter: parent.horizontalCenter
                    width: 77; height: 46; live: false; paintCursor: false
                    visible: !!captureSource && hasContent
                    captureSource: rail.visible && rail.host.previewsAllowed ? group.modelData.windows[0]?.wayland || null : null
                }
                Image { anchors.horizontalCenter: parent.horizontalCenter; visible: !shot.visible; width: 42; height: 42; source: group.modelData.icon }
                Rectangle {
                    visible: group.modelData.windows.length>1
                    anchors.right: parent.right; width: Math.max(19,count.implicitWidth+8); height: 19
                    radius: 10; color: "#22242d"; border.color: "#60ffffff"
                    Ui.Ink { id: count; anchors.centerIn: parent; color: "white"; font.pixelSize: 11; text: group.modelData.windows.length }
                }
                Ui.Ink { width: parent.width; y: 49; color: "white"; horizontalAlignment: Text.AlignHCenter; text: group.modelData.name; font.pixelSize: 11 }
            }
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: {
                    const members=group.modelData.windows
                    if (members.length) rail.host.activate([members[members[0].activated ? members.length-1 : 0]])
                }
            }
            onClicked: {
                const members=modelData.windows.slice().reverse()
                for (const member of members) rail.host.activate([member],true)
            }
        }
    }
}
