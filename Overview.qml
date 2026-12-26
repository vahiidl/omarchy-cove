pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Commons
import "ui" as Ui
import "ui/WindowModel.js" as Windows
import "ui/DockModel.js" as Model

PanelWindow {
    id: view
    required property var host
    screen: Quickshell.screens.find(s=>s.name===Hyprland.focusedMonitor?.name) || Quickshell.screens[0]
    anchors { left: true; top: true; right: true; bottom: true }
    WlrLayershell.namespace: "cove-overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    color: "#88202430"
    readonly property int current: Hyprland.monitorFor(screen)?.activeWorkspace?.id || 1
    readonly property var studio: host.prefs.studio || ({})
    property string displayName: ""
    property int editing: 0
    function desktopName(id) { return studio.names?.[id] || qsTr("Desktop %1").arg(id) }
    function rank(id) {
        const n=(studio.order || []).indexOf(id)
        return n<0 ? 10000+id : n
    }
    function reorder(from,to) {
        if (from===to || !to) return
        host.customize("order",Model.move(spaces,spaces.indexOf(from),spaces.indexOf(to)))
    }
    readonly property var spaces: Array.from(new Set([current,...Hyprland.workspaces.values.filter(s=>s.id>0).map(s=>s.id),...host.addedSpaces,...Object.keys(studio.names || {}).map(Number),...Object.keys(studio.walls || {}).map(Number)])).sort((a,b)=>rank(a)-rank(b))
    readonly property int next: Windows.nextSpace(current,spaces)
    property var clients: Hyprland.toplevels.values
    readonly property var windows: {
        const list=[]
        for (const t of clients) {
            if (!Windows.visible(t,current,true)) continue
            const id=t.wayland?.appId || t.lastIpcObject.class
            const app=DesktopEntries.heuristicLookup(id)
            const key=Windows.isSettings(t) ? "cove-settings" : Model.appKey(app?.id || id,host.defaults,host.shellConfig.dock?.pinned || [])
            if (host.filterApp && key!==host.filterApp) continue
            const monitor=t.monitor?.name || ""
            if (displayName && displayName!==monitor) continue
            list.push({monitor,client:t,space:Windows.workspace(t),title:host.privateSession ? app?.name || id : t.title || app?.name || id,icon:host.coveIcon(app?.icon || id,key)})
        }
        return list.sort((a,b)=>a.monitor.localeCompare(b.monitor))
    }
    function closeView() { host.overview=false }
    function select(id) {
        if (host.locked || !(id>0)) return
        Hyprland.dispatch('hl.dsp.focus({ workspace = "'+id+'" })')
        closeView()
    }
    function add() {
        const id=next
        if (!id) return
        host.addedSpaces=host.addedSpaces.concat(id)
        return id
    }
    function move(client,id) {
        if (!client || host.locked || !spaces.includes(id) || !Windows.selector(client)) return
        host.moveWindow(client,id)
    }
    function choose(row) {
        if (row?.client && !host.locked) host.activate([row.client])
        closeView()
    }
    MouseArea { anchors.fill: parent; onClicked: view.closeView() }
    Item {
        anchors.fill: parent; focus: true
        Keys.onEscapePressed: view.closeView()
        Keys.onReturnPressed: view.choose(view.windows[grid.currentIndex])
        Keys.onRightPressed: grid.moveCurrentIndexRight()
        Keys.onLeftPressed: grid.moveCurrentIndexLeft()
        Keys.onUpPressed: grid.moveCurrentIndexUp()
        Keys.onDownPressed: grid.moveCurrentIndexDown()
        Keys.onPressed: event=>{
            if (!view.editing && event.key>=Qt.Key_1 && event.key<=Qt.Key_9) {
                event.accepted=true
                view.select(view.spaces[event.key-Qt.Key_1])
            }
        }
        Flickable {
            id: strip
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width-48,desktops.width); height: 130
            contentWidth: desktops.width; clip: true
            boundsBehavior: Flickable.StopAtBounds
            Row {
                id: desktops
                y: 22; spacing: 16
                Repeater {
                    model: view.spaces.concat(view.next ? [0] : [])
                    Rectangle {
                        id: space
                        required property int modelData
                        width: modelData ? 154 : 70; height: 92; radius: 16
                        color: target.containsDrag ? "#2282ed" : "#b72e3441"
                        border.width: 2
                        border.color: modelData===view.current || mouse.containsMouse ? "#88caff" : "#55ffffff"
                        Item {
                            visible: !!space.modelData
                            x: 7; y: 7; width: parent.width-14; height: 54; clip: true
                            Image {
                                anchors.fill: parent; fillMode: Image.PreserveAspectCrop
                                readonly property string file: view.studio.walls?.[space.modelData] || view.studio.pair?.[view.host.prefs.appearance ? "night" : "day"] || ""
                                source: file ? "file://"+file.split("/").map(encodeURIComponent).join("/") : view.host.desktopImage || Qt.resolvedUrl("assets/arc-"+(view.host.prefs.appearance===0 ? "light" : "dark")+".png")
                                sourceSize.width: 300; asynchronous: true
                            }
                            Repeater {
                                model: view.windows.filter(w=>w.space===space.modelData).slice(0,8)
                                Rectangle {
                                    required property int index
                                    required property var modelData
                                    readonly property var box: modelData.client?.lastIpcObject
                                    readonly property var output: Quickshell.screens.find(s=>s.name===modelData.monitor) || view.screen
                                    x: box?.at ? Math.max(0,(box.at[0]-output.x)*parent.width/output.width) : 6+index*26
                                    y: box?.at ? Math.max(0,(box.at[1]-output.y)*parent.height/output.height) : 6
                                    width: box?.size ? Math.max(13,box.size[0]*parent.width/output.width) : 43
                                    height: box?.size ? Math.max(13,box.size[1]*parent.height/output.height) : 38
                                    radius: 4; color: "#b5293344"; border.color: "#bbffffff"
                                    Image { source: parent.modelData.icon; anchors.centerIn: parent; width: 15; height: 15; sourceSize.width: 32 }
                                }
                            }
                        }
                        Ui.Ink {
                            visible: !space.modelData || view.editing!==space.modelData
                            y: space.modelData ? 62 : 0; width: parent.width; height: parent.height-y
                            horizontalAlignment: Text.AlignHCenter; color: "white"; font.weight: Font.DemiBold
                            font.pixelSize: space.modelData ? 13 : 30
                            text: space.modelData ? view.desktopName(space.modelData) : "+"
                        }
                        MouseArea {
                            id: mouse; anchors.fill: parent; hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            drag.target: space.modelData ? ghost : null
                            drag.smoothed: false
                            onPressed: event=>{
                                const p=mapToItem(ghost.parent,event.x,event.y)
                                ghost.x=p.x-45; ghost.y=p.y-16
                            }
                            onPositionChanged: if (drag.active) ghost.Drag.active=true
                            onReleased: if (ghost.Drag.active) ghost.Drag.drop()
                            onCanceled: ghost.Drag.cancel()
                            onClicked: event=>{
                                if (event.button===Qt.LeftButton) view.select(space.modelData || view.add())
                                else if (space.modelData) {
                                    view.editing=space.modelData
                                    rename.text=view.desktopName(space.modelData)
                                    rename.forceActiveFocus()
                                    rename.selectAll()
                                }
                            }
                        }
                        TextInput {
                            id: rename; visible: !!space.modelData && view.editing===space.modelData
                            x: 6; y: 65; width: parent.width-12; height: 24; color: "white"; maximumLength: 48
                            horizontalAlignment: Text.AlignHCenter; selectByMouse: true
                            Keys.onEscapePressed: view.editing=0
                            onAccepted: { view.host.entry("names",String(space.modelData),text.trim()); view.editing=0 }
                        }
                        Rectangle {
                            id: ghost; parent: view.contentItem; z: 8
                            visible: Drag.active; color: "#1265d3"; width: 90; height: 32; radius: 9
                            readonly property int desktopId: space.modelData
                            Drag.keys: ["cove-space"]; Drag.hotSpot.x: 45; Drag.hotSpot.y: 16
                            Ui.Ink { anchors.centerIn: parent; width: 82; color: "white"; text: view.desktopName(ghost.desktopId) }
                        }
                        DropArea {
                            id: target; anchors.fill: parent; keys: ["cove-window","cove-space"]
                            onDropped: drop=>{
                                if (drop.source.desktopId) view.reorder(drop.source.desktopId,space.modelData)
                                else view.move(drop.source.client,space.modelData || view.add())
                            }
                        }
                        Ui.CoveButton {
                            anchors.right: parent.right; anchors.top: parent.top
                            text: "×"; ink: "white"; Accessible.name: qsTr("Forget empty desktop")
                            visible: view.host.addedSpaces.includes(space.modelData) &&
                                !Hyprland.workspaces.values.some(w=>w.id===space.modelData) &&
                                !view.clients.some(t=>Windows.workspace(t)===space.modelData)
                            onClicked: view.host.addedSpaces=view.host.addedSpaces.filter(id=>id!==space.modelData)
                        }
                    }
                }
            }
        }
        Ui.Ink {
            y: 131; anchors.horizontalCenter: parent.horizontalCenter; color: "white"; font.pixelSize: 15
            visible: Quickshell.screens.length===1
            text: qsTr("Drag windows or desktops to rearrange  ·  Right-click a desktop to rename")
        }
        Row {
            y: 126; anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
            Repeater {
                model: Quickshell.screens.length>1 ? [""].concat(Quickshell.screens.map(s=>s.name)) : []
                Ui.CoveButton {
                    required property string modelData
                    text: modelData || qsTr("All Displays"); ink: "white"
                    fill: view.displayName===modelData ? "#2279e8" : "#404453"
                    onClicked: view.displayName=modelData
                }
            }
        }
        GridView {
            id: grid
            anchors.horizontalCenter: parent.horizontalCenter
            y: 178; width: Math.max(240,parent.width-56); height: Math.max(100,parent.height-y-24); clip: true
            readonly property int columns: Math.max(1,Math.min(count,Math.ceil(width/480)))
            cellWidth: Math.floor(width/columns)
            cellHeight: Math.min(438,Math.max(216,Math.min(height,cellWidth*.68)))
            model: view.windows
            currentIndex: 0
            delegate: Item {
                id: card
                required property int index
                required property var modelData
                width: grid.cellWidth; height: grid.cellHeight
                Rectangle {
                    anchors.fill: parent; anchors.margins: 10; radius: 18
                    color: "#a61d1e26"
                    border.width: 2
                    Behavior on border.color { ColorAnimation { duration: view.studio.reduceMotion ? 0 : Style.duration(130) } }
                    border.color: card.GridView.isCurrentItem ? "#91cbff" : "#42ffffff"
                    Ui.AppTile {
                        anchors.centerIn: parent; width: 68; visible: !preview.visible
                        icon: card.modelData.icon; name: card.modelData.title; options: view.host.prefs
                    }
                    ScreencopyView {
                        id: preview
                        readonly property real ratio: sourceSize.width/Math.max(1,sourceSize.height) || 1.6
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(parent.width-28,(parent.height-74)*ratio)
                        height: width/ratio; y: (parent.height-height-46)/2
                        visible: !!captureSource && hasContent
                        captureSource: view.host.locked || view.host.privateSession || view.host.prefs.windowPreviews===false ? null : card.modelData.client?.wayland || null
                        paintCursor: false; live: false
                    }
                    Ui.Ink {
                        x: 14; width: parent.width-28; y: parent.height-48; height: 39; color: "white"
                        horizontalAlignment: Text.AlignHCenter; font.weight: Font.Medium
                        text: (Quickshell.screens.length>1 ? card.modelData.monitor+"  ·  " : "")+(card.modelData.space>0 ? view.desktopName(card.modelData.space)+"  ·  " : "")+card.modelData.title
                    }
                    MouseArea {
                        anchors.fill: parent; hoverEnabled: true; preventStealing: true
                        onEntered: grid.currentIndex=card.index
                        drag.target: proxy
                        drag.smoothed: false
                        onPressed: event=>{
                            const p=mapToItem(proxy.parent,event.x,event.y)
                            proxy.x=p.x-proxy.width/2; proxy.y=p.y-proxy.height/2
                        }
                        onReleased: if (proxy.Drag.active) proxy.Drag.drop()
                        onClicked: view.choose(card.modelData)
                        onCanceled: proxy.Drag.cancel()
                        onPositionChanged: if (drag.active && !proxy.Drag.active) proxy.Drag.active=true
                    }
                    Ui.AppTile {
                        id: proxy
                        parent: view.contentItem; z: 8; width: 58
                        readonly property var client: card.modelData.client
                        visible: Drag.active; icon: card.modelData.icon; name: card.modelData.title
                        Drag.keys: ["cove-window"]; Drag.hotSpot.x: 29; Drag.hotSpot.y: 29
                    }
                }
            }
        }
    }
}
