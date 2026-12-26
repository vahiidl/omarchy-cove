pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Commons as Commons
import "ui" as CoveUi

PanelWindow {
    id: win
    required property var host
    signal dismiss()
    screen: Quickshell.screens.find(s=>s.name===Hyprland.focusedMonitor?.name) || Quickshell.screens[0]
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.namespace: "cove-apps"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    color: "#41000000"
    readonly property bool dark: host.prefs.appearance !== 0
    readonly property color ink: dark ? "white" : "#1d1e23"
    readonly property var all: DesktopEntries.applications.values.filter(a=>!a.noDisplay && a.name)
        .sort((a,b)=>a.name.localeCompare(b.name))
    readonly property var results: {
        const q = search.text.trim().toLowerCase()
        return q ? all.filter(a=>(a.name+" "+a.id+" "+(a.keywords || []).join(" ")).toLowerCase().includes(q)) : all
    }
    property var dragged: null
    readonly property string edge: host.shellConfig.dock?.position || "bottom"
    readonly property bool vertical: edge!=="bottom"
    DockOrder {
        id: custom
        home: win.host.home; pins: win.host.shellConfig.dock?.pinned || []
        workspace: win.host.prefs.separatePins ? Math.max(0,Hyprland.monitorFor(win.screen)?.activeWorkspace?.id || 0) : 0
    }
    readonly property var arrangement: custom.workspace>0 ? custom : host.arrangement
    readonly property var pins: arrangement.effectivePins
    readonly property int targetSlot: Math.max(12,Math.min(50,Math.floor(((vertical ? height : width)-60)/Math.max(1,pins.length+1))))
    readonly property int insertAt: Math.max(0,Math.min(pins.length,Math.floor(((vertical ? ghost.y+27-dropBar.y : ghost.x+27-dropBar.x)-7)/targetSlot)))
    readonly property bool canDrop: !!dragged && dropBar.contains(Qt.point(ghost.x+27-dropBar.x,ghost.y+27-dropBar.y))
    function finishDrag() {
        const app=dragged
        const at=insertAt
        const accepted=canDrop && !host.locked && !arrangement.busy
        dragged=null
        if (!accepted) return
        const next=pins.filter(id=>id!==app.id)
        next.splice(at,0,app.id)
        arrangement.commit({pins:next,order:[],appsIndex:arrangement.appsIndex})
        dismiss()
    }
    Rectangle {
        id: dropBar
        visible: !!win.dragged; z: 5; radius: 19
        border.color: win.canDrop ? "#2a99ff" : "#44ffffff"; border.width: 2
        color: win.dark ? "#ef343438" : "#eff3f5fa"
        readonly property real length: 14+win.targetSlot*(win.pins.length+1)
        width: win.vertical ? 64 : length; height: win.vertical ? length : 64
        x: win.vertical ? (win.edge==="left" ? 6 : parent.width-width-6) : (parent.width-width)/2
        y: win.vertical ? (parent.height-height)/2 : parent.height-height-6
        Repeater {
            model: win.pins
            CoveUi.AppTile {
                required property string modelData
                required property int index
                readonly property real offset: 7+win.targetSlot*(index+(index>=win.insertAt?1:0))
                x: win.vertical ? 9 : offset; y: win.vertical ? offset : 9
                width: win.targetSlot-4; icon: win.host.coveIcon(DesktopEntries.byId(modelData)?.icon || modelData,modelData)
                name: modelData; options: win.host.prefs
            }
        }
    }
    CoveUi.AppTile {
        id: ghost; z: 8; visible: !!win.dragged
        width: 54; name: win.dragged?.name || ""
        icon: win.dragged ? win.host.coveIcon(win.dragged.icon,win.dragged.id) : ""
        options: win.host.prefs
    }
    function launch(app) {
        if (!app || host.locked) return
        app.execute()
        dismiss()
    }
    MouseArea { anchors.fill: parent; onClicked: win.dismiss() }
    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: Math.min(912,parent.width-36)
        readonly property int room: Math.max(116,parent.height-124)
        readonly property int rows: Math.max(1,Math.min(4,Math.floor(room/116)))
        readonly property int rowHeight: Math.min(128,Math.floor(room/rows))
        height: 88+rowHeight*rows
        radius: 26
        // The surrounding scrim stays below Hyprland's 0.30 blur threshold.
        color: Qt.alpha(win.dark ? "#222228" : "#f6f6f9",
                        win.host.prefs.blur===false ? 1 : 0.66+0.20*(win.host.prefs.glass ?? 0.6))
        border.color: win.dark ? "#35ffffff" : "#1e000000"
        MouseArea { anchors.fill: parent; onClicked: { pin.visible=false; search.forceActiveFocus() } }
        Rectangle {
            x: 20; y: 18; width: panel.width-40; height: 38; radius: 15
            color: win.dark ? "#16ffffff" : "#0f000000"
            Rectangle {
                x: 15; y: 11; width: 13; height: 13; radius: 7; opacity: 0.6
                color: "transparent"; border.width: 2; border.color: win.ink
                Rectangle { x: 10; y: 12; width: 8; height: 2; color: win.ink; rotation: 45; radius: 1 }
            }
            CoveUi.Ink { x: 39; height: parent.height; visible: !search.text; color: win.ink; opacity: 0.56; text: qsTr("Search apps"); font.pixelSize: 15 }
            TextInput {
                id: search
                x: 39; width: parent.width-54; height: parent.height
                focus: true; clip: true; color: win.ink
                verticalAlignment: TextInput.AlignVCenter
                font.family: "Adwaita Sans"; font.pixelSize: 15
                onTextChanged: { scroll.reset(); grid.currentIndex=0; grid.positionViewAtBeginning(); pin.visible=false }
                onAccepted: win.launch(win.results[Math.max(grid.currentIndex,0)])
                Keys.onEscapePressed: if (pin.visible) pin.visible=false; else win.dismiss()
                Keys.onDownPressed: grid.moveCurrentIndexDown()
                Keys.onUpPressed: grid.moveCurrentIndexUp()
                Keys.onLeftPressed: event=> { if (text) event.accepted=false; else grid.moveCurrentIndexLeft() }
                Keys.onRightPressed: event=> { if (text) event.accepted=false; else grid.moveCurrentIndexRight() }
            }
        }
        GridView {
            id: grid
            readonly property int columns: Math.max(1,Math.floor((panel.width-30)/122))
            anchors.horizontalCenter: parent.horizontalCenter
            y: 72
            width: cellWidth*columns
            height: cellHeight*panel.rows
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            cellWidth: Math.floor((panel.width-30)/columns)
            cellHeight: panel.rowHeight
            snapMode: GridView.SnapToRow
            highlightMoveDuration: 0
            pixelAligned: true
            CoveUi.RowScroll {
                id: scroll
                view: grid; step: panel.rowHeight
                duration: Commons.Style.duration(155)
            }
            model: win.results
            onContentYChanged: pin.visible=false
            onCurrentIndexChanged: scroll.reset()
            delegate: Item {
                id: cell
                required property var modelData
                required property int index
                width: grid.cellWidth; height: grid.cellHeight
                // Fade the edge rows during travel. Every resting page fits exactly.
                readonly property real topEdge: y-grid.contentY
                opacity: Math.max(0,Math.min(1,1+topEdge/60,1+(grid.height-height-topEdge)/60))
                CoveUi.AppTile {
                    x: Math.round((cell.width-width)/2); y: 7; width: Math.min(64,cell.height-60)
                    options: win.host.prefs
                    icon: win.host.coveIcon(cell.modelData.icon,cell.modelData.id)
                    name: cell.modelData.name
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.min(75,cell.height-49); width: Math.min(cell.width-6,label.implicitWidth+14); height: label.contentHeight+6
                    radius: 8
                    color: cell.GridView.isCurrentItem ? "#1677e7" : mouse.containsMouse ? "#26888888" : "transparent"
                    CoveUi.Ink {
                        id: label
                        y: 3; width: cell.width-22
                        anchors.horizontalCenter: parent.horizontalCenter
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        color: cell.GridView.isCurrentItem ? "white" : win.ink
                        text: cell.modelData.name
                    }
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent; hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    preventStealing: true
                    drag.target: ghost
                    drag.smoothed: false
                    drag.threshold: 8
                    onPressed: event=>{
                        const p=mapToItem(ghost.parent,event.x,event.y)
                        ghost.x=p.x-27; ghost.y=p.y-27
                    }
                    onPositionChanged: if (drag.active && pressedButtons===Qt.LeftButton) win.dragged=cell.modelData
                    onReleased: if (win.dragged) win.finishDrag()
                    onCanceled: win.dragged=null
                    onClicked: event=> {
                        if (event.button===Qt.LeftButton) { win.launch(cell.modelData); return }
                        const pos = mapToItem(panel,event.x,event.y)
                        pin.appId=cell.modelData.id
                        pin.x=Math.min(pos.x,panel.width-pin.width-10)
                        pin.y=Math.min(pos.y,panel.height-pin.height-10)
                        pin.visible=true
                    }
                }
            }
        }
        CoveUi.Ink { anchors.centerIn: parent; color: win.ink; opacity: 0.7; visible: !grid.count; text: qsTr("No apps found") }
        MouseArea { anchors.fill: parent; visible: pin.visible; onClicked: pin.visible=false }
        CoveUi.CoveButton {
            id: pin
            property string appId
            readonly property bool pinned: win.pins.includes(appId)
            visible: false; width: 160; height: 36; radius: 11
            fill: win.dark ? "#434449" : "white"; ink: win.ink
            text: pinned ? qsTr("Remove from Dock") : qsTr("Keep in Dock")
            onClicked: {
                win.arrangement.togglePin(appId)
                visible=false
            }
        }
    }
}
