pragma ComponentBehavior: Bound
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Commons
import "ui" as CoveUi
import "ui/Backend.js" as Backend
import "ui/WindowModel.js" as Windows
import "ui/DockModel.js" as Model

PanelWindow {
    id: dock
    required property var modelData
    required property var host
    required property var config
    required property var options
    screen: modelData
    readonly property var studio: options.studio || ({})
    function label(text) { return host.translated ? host.translated(text) : text }
    function timing(ms) { return studio.reduceMotion ? 0 : Style.duration(ms) }
    readonly property string edge: config.position || "bottom"
    readonly property bool vertical: edge==="left" || edge==="right"
    readonly property bool trailing: edge==="bottom" || edge==="right"
    readonly property var monitor: Hyprland.monitorFor(screen)
    property var clients: Hyprland.toplevels.values
    property int workspace: monitor?.activeWorkspace?.id ?? -1
    readonly property var localClients: clients.filter(t=>t.workspace?.id===workspace)
    readonly property int full: localClients.reduce((m,t)=>Math.max(m,t.lastIpcObject?.fullscreen || 0),0)
    readonly property string mode: Model.mode(config.visibility,full,localClients.length>0)
    readonly property bool always: mode==="reserve"
    readonly property bool up: always || previewHeld || handle.pressed || track.dragging || edgeTrigger.hovered || track.containsMouse || linger.running || !!contextId || !!motion.request
    readonly property var fileSlots: ["dockDownloads","dockTrash"].filter(key=>options[key] ?? options.dockFiles ?? true)
    readonly property int tailSpace: fileSlots.length ? fileSlots.length*slot+18 : 14
    property real resizeLevel: -1
    readonly property int side: Math.round(34+24*(resizeLevel>=0 ? resizeLevel : options.dockSize ?? 0.44))
    readonly property int slot: Math.max(19,Math.min(side+10,Math.floor(((vertical ? screen.height-56 : screen.width)-40)/Math.max(items.length+fileSlots.length,1))))
    readonly property int thickness: slot+12
    // Keep the click target intact. Reserve more room on the indicator side.
    readonly property int iconSize: Math.max(16,slot-10)
    readonly property int iconInset: 3
    readonly property int indicatorInset: Model.indicatorInset(thickness,iconSize,iconInset)
    readonly property int length: 20 + items.length*slot+tailSpace
    readonly property var arrangement: custom.workspace>0 ? custom : host.arrangement
    DockOrder {
        id: custom
        home: dock.host.arrangement.home
        pins: dock.config.pinned || []
        workspace: dock.options.separatePins && dock.workspace>0 ? dock.workspace : 0
    }
    readonly property var pins: arrangement.effectivePins
    readonly property var items: collect()
    property string contextId: ""
    property string bouncing: ""
    readonly property bool moving: options.animations!==false && timing(1)>0
    readonly property real strength: moving ? options.magnification ?? 0.62 : 0
    readonly property bool previewHeld: previewHover.hovered || gesture.pressed
    onPreviewHeldChanged: {
        if (previewHeld) hideLabel.stop()
        else if (!hoveredId) hideLabel.restart()
    }
    property real menuSlot: 0
    readonly property bool fileMenu: contextId.startsWith("file:")
    readonly property bool pointing: !fileMenu && !stack.visible && !handle.pressed &&
        (!!contextId || previewHeld || (track.containsMouse && track.along < handle.offset)) && !track.dragging && up
    readonly property real room: Math.max(0, ((vertical ? height : width)-length)/2-3)
    readonly property real zoom: Math.min(strength,room / Math.max(1,iconSize*0.43))
    property real spread: pointing ? iconSize*zoom*0.43 : 0
    Behavior on spread { NumberAnimation { duration: dock.timing(dock.studio.waveMs ?? 130); easing.type: Easing.OutCubic } }
    // Use fixed hit cells. Magnifying or replacing the visual delegates must
    // never move the pointer between targets or restart a tooltip.
    readonly property real pointerSlot: contextId ? menuSlot : previewHeld ? hint.index : (track.along-10)/slot-0.5
    // Two animated values drive the whole wave, independent of pin count.
    // The logical target remains fixed even while the wave catches up.
    // Pointer devices can report many samples before one frame. Advance
    // the visual center once per frame, keeping click routing synchronous.
    property real waveCenter: 0
    readonly property int followMs: timing(Math.min(90,studio.waveMs ?? 130))
    readonly property bool following: visible && pointing && !contextId && zoom>0 && followMs>0
    onFollowingChanged: if (pointing) waveCenter=pointerSlot
    onPointingChanged: if (pointing && !following) waveCenter=pointerSlot
    onPointerSlotChanged: if (!following && pointing) waveCenter=pointerSlot
    FrameAnimation {
        running: dock.following && dock.pointerSlot!==dock.waveCenter
        onTriggered: {
            const delta=dock.pointerSlot-dock.waveCenter
            const residual=delta*Math.exp(-4000*frameTime/dock.followMs)
            dock.waveCenter=dock.pointerSlot-(Math.abs(residual)*dock.slot<.25 ? 0 : residual)
        }
    }
    readonly property int hoverIndex: pointing ? Math.max(0,Math.min(items.length-1,Math.round(pointerSlot))) : -1
    readonly property string hoveredId: contextId || track.dragging ? "" : items[hoverIndex]?.id || ""
    property string labelId: ""
    onHoveredIdChanged: {
        if (contextId || track.dragging) { showLabel.stop(); hideLabel.stop(); labelId=""; return }
        if (hoveredId) {
            hideLabel.stop()
            if (labelId) labelId=hoveredId
            else showLabel.restart()
        } else {
            showLabel.stop()
            hideLabel.restart()
        }
    }
    Timer { id: showLabel; interval: 155; onTriggered: dock.labelId=dock.hoveredId }
    Timer { id: hideLabel; interval: 85; onTriggered: if (!dock.previewHeld) dock.labelId="" }
    readonly property int duration: timing(studio.slideMs ?? 170)
    readonly property bool privateSession: !!host.privateSession || host.locked
    readonly property bool previewsAllowed: !privateSession && options.windowPreviews!==false
    onPrivateSessionChanged: if (privateSession) { contextId=""; labelId=""; track?.cancelGesture() }
    readonly property bool dark: options.appearance !== 0
    readonly property color ink: dark ? "white" : "#1d1d23"
    color: "transparent"
    visible: mode!=="off" && !host.locked && items.length>0
    WlrLayershell.namespace: "cove-dock"
    WlrLayershell.layer: WlrLayer.Top
    // Hyprland routes menu input through the grab. Requesting exclusive
    // layer focus in the same commit cancels that grab. Only compositors
    // without the Hyprland grab need the layer to request keys.
    readonly property bool hyprlandSession: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
    readonly property bool useFocusGrab: hyprlandSession && !!monitor
    WlrLayershell.keyboardFocus: !hyprlandSession && menuArmed
        ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    property bool menuArmed: false
    Timer {
        id: armMenu
        interval: 60
        onTriggered: {
            dock.menuArmed=!!dock.contextId
            if (dock.menuArmed) keyHandler.forceActiveFocus()
        }
    }
    HyprlandFocusGrab {
        active: dock.menuArmed && dock.useFocusGrab
        windows: [dock]
        onCleared: {
            if (!dock.menuArmed) return
            dock.menuArmed=false
            if (track.containsMouse || menuHover.hovered || stackHover.hovered) menuTimeout.restart()
            else dock.contextId=""
        }
    }
    Item {
        id: keyHandler
        focus: !!dock.contextId
        Keys.onEscapePressed: dock.contextId=""
        Keys.onPressed: event=>{
            if (!menu.visible || !dock.menuArmed) return
            const n=menu.rows.length
            let i=menu.cursor
            switch (event.key) {
            case Qt.Key_Down: i=(i+1)%n; break
            case Qt.Key_Up: i=i<=0?n-1:i-1; break
            case Qt.Key_Home: i=0; break
            case Qt.Key_End: i=n-1; break
            case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space:
                if (i>=0 && i<n && !event.isAutoRepeat) dock.choose(menu.selected,menu.rows[i])
                event.accepted=true
                return
            default: return
            }
            event.accepted=true
            menu.cursor=i
            commands.contentY=Math.max(0,Math.min(i*menu.rowHeight,Math.max(commands.contentY,(i+1)*menu.rowHeight-commands.height)))
            menuTimeout.restart()
        }
    }
    anchors {
        top: dock.edge !== "bottom"
        bottom: dock.edge !== "top"
        left: dock.edge !== "right"
        right: dock.edge !== "left"
    }
    // Never resize an anchored Wayland surface to open a menu. The mask
    // leaves unused transparent space available to windows behind the Dock.
    implicitWidth: vertical ? Math.min(screen.width,thickness+266) : 0
    implicitHeight: vertical ? 0 : Math.min(screen.height,thickness+404)
    onWorkspaceChanged: { contextId=""; track?.cancelGesture() }
    onVisibleChanged: if (!visible) contextId = ""
    onContextIdChanged: {
        arrangeMenu=false
        // Switching targets stays on one surface. Keep the existing grab
        // so Escape cannot land in the application during a re-arm gap.
        if (contextId) {
            if (!menuArmed) armMenu.restart()
            else keyHandler.forceActiveFocus()
            menuTimeout.restart()
        } else {
            armMenu.stop()
            menuTimeout.stop()
            menuArmed=false
            stack.reset()
        }
    }
    onItemsChanged: {
        if (contextId && !fileMenu && !stack.visible && Model.iconIndex(items,contextId)<0) contextId = ""
        if (rects) for (const address of Object.keys(rects)) {
            if (!clients.some(t=>t.address===address)) delete rects[address]
        }
    }
    onFileSlotsChanged: {
        const key=fileMenu ? contextId.slice(5) : contextId==="cove-downloads" ? "dockDownloads" : contextId==="cove-trash" ? "dockTrash" : ""
        if (key && !fileSlots.includes(key)) contextId=""
    }
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: always ? thickness+6 : 0
    mask: Region {
        item: hit
        Region { item: bridge.visible ? bridge : null }
        Region { item: menu.visible ? menu : null }
        Region { item: stack.visible ? stack : null }
        Region { item: undo.visible ? undo : null }
    }

    function collect() {
        const records = new Map()
        const entries = DesktopEntries.applications.values.length
        function add(id,entry) {
            if (records.has(id)) return records.get(id)
            const icon = entry?.icon || (id==="zen" ? "zen-browser" : id)
            const item = {id:id, name:entry?.name || id.split(".").pop(),
                          icon:host.coveIcon(icon,id),
                          entry:entry,windows:[]}
            records.set(id,item)
            return item
        }
        for (const id of pins) {
            const app = DesktopEntries.byId(id) || (host.defaults[id] && DesktopEntries.byId(host.defaults[id]))
            if (app) add(id,app)
        }
        for (const t of clients) {
            if (!Windows.visible(t,workspace,options.dockScope===1)) continue
            const w=t.wayland
            const appId=w?.appId || t.lastIpcObject.class
            const minimized=t.workspace.name==="special:minimized"
            const settings=Windows.isSettings(t)
            const app=settings ? null : DesktopEntries.heuristicLookup(appId) || DesktopEntries.byId(appId)
            const id=settings ? "cove-settings" : Model.appKey(app?.id || appId,host.defaults,pins)
            const item=add(id,app)
            if (settings) {
                item.name=dock.label("System Settings")
                item.icon=host.coveIcon("preferences-system")
            }
            item.windows.push({address:t.address,title:privateSession ? item.name : t.title || w?.title || item.name,app:app,active:t.activated,workspace:t.workspace.id,
                origin:Windows.origin(t),urgent:!!t.urgent || !!t.lastIpcObject?.urgent,
                minimized:minimized})
        }
        const result = Array.from(records.values())
        const recent=[]
        if (studio.recentApps && !privateSession) for (const id of host.recentApps || []) {
            const app=DesktopEntries.byId(id)
            if (app && !records.has(Model.appKey(id,host.defaults,pins))) recent.push(Object.assign({recent:true},add(id,app)))
            if (recent.length>=3) break
        }

        const position = arrangement.appsIndex
        const initial = result[0]?.id==="vahid.cove-menu" ? 1 : 0
        result.splice(position<0 ? initial : Math.min(result.length,position),0,{
            id:"cove-launchpad",name:dock.label("Apps"),icon:Qt.resolvedUrl("assets/grid.svg").toString(),entry:null,windows:[]})
        return Model.ordered(Model.expand(result),arrangement.order).concat(recent)
    }
    property var rects: ({})
    Motion { id: motion; dock: dock }
    function destination(appId) {
        const index=Model.iconIndex(items,appId)
        const cell=index<0 ? null : cells.itemAt(index)
        // The animation layer covers the screen, whereas the Dock surface
        // is anchored to the configured monitor edge.
        const center=cell && cell.entryData.id===appId ? cell.center() : Qt.point(shelf.width/2,shelf.height/2)
        const reserved=monitor?.lastIpcObject?.reserved || [0,0,0,0]
        return Model.overlayPoint(edge,screen.width,screen.height,width,height,
                                  reserved,shelf.x+center.x,shelf.y+center.y)
    }
    function animate(item,task) {
        motion.start(task,item)
    }
    // A focus change can temporarily leave the Repeater without a cell.
    // Keep popups anchored to the magnified slot across delegate rebuilds.
    function slotCenter(index) {
        return 10+(index+0.5)*slot + spread*Model.push(index-waveCenter)
    }
    function slotReach(index) {
        return pointing ? zoom*Model.wave(index-waveCenter)*iconSize*0.5 : 0
    }
    readonly property string fileHelper: decodeURIComponent(Qt.resolvedUrl("settings_data.py").toString().replace(/^(file|qs):\/\//,""))
    function openTrash() {
        if (host.locked) return
        contextId=""
        Quickshell.execDetached(Backend.dockAction(fileHelper, ["open-trash"]))
    }
    function click(item,fresh) {
        contextId = ""
        if (moving) {
            bouncing = item.id
            bounce.restart()
        }
        if (item.id==="cove-launchpad") { host.toggleApps(); return }
        const task = Model.action(item.windows.slice(0,1),workspace)
        if (fresh || task.action==="launch") {
            if (item.entry) item.entry.execute()
            return
        }
        if (task.action==="minimize" || task.action==="restore") animate(item,task)
        else perform(task)
    }
    function perform(task) {
        if (host.locked) return
        if (task.action==="minimize") {
            const addr = task.address.replace(/^0x/,"")
            if (/^[0-9a-f]+$/i.test(addr))
                Quickshell.execDetached(["omarchy-hyprland-window-minimize","0x"+addr])
        } else host.activate([{address:task.address}])
    }
    Timer { id: linger; interval: dock.studio.hideDelay ?? 380 }
    Timer { id: bounce; interval: 160; onTriggered: dock.bouncing="" }
    Timer {
        id: menuTimeout; interval: 4800
        onTriggered: {
            if (!dock.contextId || (dock.useFocusGrab && dock.menuArmed)) return
            if (track.containsMouse || menuHover.hovered || stackHover.hovered) restart()
            else dock.contextId=""
        }
    }
    Item {
        id: hit
        HoverHandler { id: edgeTrigger; onHoveredChanged: if (!hovered) linger.restart() }
        readonly property real depth: dock.up ? dock.thickness+12+Math.ceil(dock.spread) : 3
        readonly property real span: dock.length+2*Math.ceil(dock.spread)
        width: dock.vertical ? depth : span
        height: dock.vertical ? span : depth
        x: dock.vertical ? (dock.trailing ? parent.width-width : 0) : (parent.width-width)/2
        y: dock.vertical ? (parent.height-height)/2 : (dock.trailing ? parent.height-height : 0)
    }
    Item {
        id: shelf
        readonly property var owner: dock
        property real slide: dock.up ? 6 : -dock.thickness-4
        Behavior on slide { NumberAnimation { duration: dock.duration; easing.type: Easing.OutCubic } }
        width: dock.vertical ? dock.thickness : dock.length
        height: dock.vertical ? dock.length : dock.thickness
        x: dock.vertical ? (dock.trailing ? parent.width-width-slide : slide) : (parent.width-width)/2
        y: dock.vertical ? (parent.height-height)/2 : (dock.trailing ? parent.height-height-slide : slide)
        CoveUi.DockGlass {
            anchors.centerIn: parent
            width: parent.width+(dock.vertical ? 0 : 2*dock.spread)
            height: parent.height+(dock.vertical ? 2*dock.spread : 0)
            dark: dock.dark
            tint: dock.studio.solid || dock.studio.contrast ? 1 :
                (dock.studio.dockGlass ?? ((dock.options.glass ?? 0.6)*100))/100
            contrast: !!dock.studio.contrast
            solid: !!dock.studio.solid || !!dock.studio.contrast || dock.host.blurAvailable===false
            adaptive: dock.studio.adaptive!==false
            reflection: dock.studio.dockAccent || dock.options.wallColor || "transparent"
        }
        Repeater {
            id: cells
            model: ScriptModel { values: dock.items.map(i=>i.id) }
            Item {
                id: cell
                required property int index
                required property string modelData
                readonly property var entryData: dock.items[index]?.id===modelData ? dock.items[index] :
                    dock.items.find(i=>i.id===modelData) || {id:modelData,windows:[],icon:"",name:""}
                readonly property bool held: track.dragging && index===track.sourceIndex
                property real position: track.dragging ? track.preview.indexOf(modelData) : index
                Behavior on position {
                    enabled: track.dragging && !cell.held && !dock.studio.reduceMotion
                    NumberAnimation { duration: dock.timing(dock.studio.waveMs ?? 130); easing.type: Easing.OutCubic }
                }
                readonly property real along: held ? track.along-dock.slot/2 : 10+position*dock.slot
                readonly property real across: held ? track.across-dock.slot/2 : 6
                x: dock.vertical ? across : along
                y: dock.vertical ? along : across
                width: dock.slot; height: width
                // Both wave and push saturate beyond the two nearest slots.
                readonly property real distance: dock.spread ? Math.max(-2, Math.min(2, index-dock.waveCenter)) : 0
                readonly property real lift: dock.spread ? dock.spread/Math.max(1,dock.iconSize*.43)*Model.wave(distance) : 0
                readonly property real push: dock.spread ? dock.spread*Model.push(distance) : 0
                // A minimize request is the only consumer of this point.
                function center() { return Qt.point(x+visual.x+visual.width/2,y+visual.y+visual.height/2) }
                readonly property bool bouncing: dock.bouncing===modelData
                readonly property bool urgent: dock.studio.attention!==false && entryData.windows.some(w=>w.urgent && !w.active)
                onUrgentChanged: {
                    if (urgent && dock.moving) attention.restart()
                    else { attention.stop(); visual.alert=0 }
                }
                SequentialAnimation {
                    id: attention; loops: 3
                    NumberAnimation { target: visual; property: "alert"; to: 10; duration: dock.timing(170); easing.type: Easing.OutCubic }
                    NumberAnimation { target: visual; property: "alert"; to: 0; duration: dock.timing(220); easing.type: Easing.OutCubic }
                }
                Rectangle {
                    visible: !!cell.entryData.recent && !dock.items[cell.index-1]?.recent
                    width: dock.vertical ? parent.width*.6 : 1; height: dock.vertical ? 1 : parent.height*.6
                    x: dock.vertical ? parent.width*.2 : 0; y: dock.vertical ? 0 : parent.height*.2
                    color: Qt.alpha(dock.ink,.38)
                }
                z: held ? 10 : 1+lift
                Rectangle {
                    visible: cell.held && track.removing
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: -32; width: 82; height: 26; radius: 11; color: "#c53030"
                    CoveUi.Ink { anchors.centerIn: parent; text: dock.label("Remove"); color: "white" }
                }
                Item {
                    id: visual
                    width: dock.iconSize
                    height: width
                    property real alert: 0
                    property real bounceHeight: cell.bouncing && dock.moving ? Math.min(12,dock.iconSize*.17) : 0
                    Behavior on bounceHeight { NumberAnimation { duration: dock.timing(cell.bouncing?140:190); easing.type: Easing.OutCubic } }
                    readonly property real shift: (dock.trailing ? -1 : 1)*(dock.iconInset+cell.lift*width*0.27+bounceHeight+alert)
                    x: (parent.width-width)/2 + (dock.vertical ? shift : cell.push)
                    y: (parent.height-height)/2 + (dock.vertical ? cell.push : shift)
                    // The press changes only the artwork. Hit slots, context
                    // anchors and pointer tracking always stay in shelf space.
                    property real compression: dock.moving && track.sourceIndex===cell.index &&
                        track.pressedButtons===Qt.LeftButton && !track.dragging ? .91 : 1
                    Behavior on compression {
                        NumberAnimation { duration: dock.timing(track.pressed ? 70 : 125); easing.type: Easing.OutCubic }
                    }
                    scale: cell.held ? 1.12 : (1+cell.lift*.43)*compression
                    DropArea {
                        id: incoming
                        anchors.fill: parent
                        enabled: !dock.host.locked && /%[fFuU]/.test(cell.entryData.entry?.execString || "")
                        onEntered: event=>event.accepted=event.hasUrls
                        onDropped: event=>{
                            const urls=Array.from(event.urls).map(String)
                            if (!urls.length || urls.length>32 || urls.some(u=>!u.startsWith("file:///"))) return
                            Quickshell.execDetached(Backend.dockAction(dock.fileHelper, ["drop",cell.entryData.entry.id,...urls]))
                            event.accept(Qt.CopyAction)
                        }
                    }
                    Rectangle { anchors.fill: parent; radius: 11; color: "#99418cf5"; visible: incoming.containsDrag }
                    CoveUi.AppTile {
                        anchors.fill: parent
                        options: dock.options
                        icon: cell.entryData.icon
                        name: cell.entryData.name
                    }
                    Rectangle {
                        readonly property int amount: !cell.entryData.appKey && dock.host.badges ?
                            Math.max(...[cell.entryData.name,cell.entryData.id,cell.entryData.entry?.icon || ""].map(i=>dock.host.badges.get(i.toLowerCase()) || 0)) : 0
                        visible: amount>0
                        y: -3; height: 17; width: Math.max(height,badge.implicitWidth+8); radius: 9
                        x: parent.width-width+4; color: "#fc383d"; border.color: "#87ffffff"
                        CoveUi.Ink { id: badge; anchors.centerIn: parent; font.pixelSize: 11; font.weight: Font.Bold; color: "white"; text: parent.amount>99 ? "99+" : String(parent.amount) }
                    }
                }
                Rectangle {
                    visible: !cell.held && dock.options.indicators !== false && cell.entryData.windows.length>0
                    readonly property real along: cell.push+(cell.width-width)/2
                    readonly property real across: (dock.trailing ? cell.width+6-dock.indicatorInset : dock.indicatorInset-6)-width/2
                    width: 4; height: 4; radius: 2
                    color: cell.urgent ? "#ffac39" : dock.ink
                    x: dock.vertical ? across : along
                    y: dock.vertical ? along : across
                }
            }
        }
        CoveUi.DockTrack {
            id: track
            slot: dock.slot
            vertical: dock.vertical
            items: dock.items
            pins: dock.pins
            busy: dock.arrangement.busy
            trailing: dock.trailing
            onExited: linger.restart()
            onDraggingChanged: if (dragging) dock.contextId = ""
            onReorder: change=>{ if (!dock.host.locked) dock.arrangement.commit(change) }
            onActivate: (item,button,fresh)=>{
                if (dock.host.locked) return
                if (button===Qt.RightButton) {
                    dock.menuSlot = (along-10)/slot-0.5
                    dock.contextId = dock.contextId===item.id || !dock.menuActions(item).length ? "" : item.id
                    commands.contentY = 0
                } else dock.click(item,fresh)
            }
        }
        MouseArea {
            id: handle
            readonly property int offset: 10+dock.items.length*dock.slot
            x: dock.vertical ? 0 : offset; y: dock.vertical ? offset : 0
            width: dock.vertical ? shelf.width : 14; height: dock.vertical ? 14 : shelf.height
            hoverEnabled: true; cursorShape: dock.vertical ? Qt.SizeHorCursor : Qt.SizeVerCursor
            property real start
            function coordinate() { return dock.vertical ? mapToGlobal(mouseX,mouseY).x : mapToGlobal(mouseX,mouseY).y }
            onPressed: { start=coordinate(); dock.contextId="" }
            onPositionChanged: if (pressed)
                dock.resizeLevel=Math.min(1,Math.max(0,(dock.options.dockSize ?? .44)+(coordinate()-start)*(dock.trailing?-1:1)/96))
            onReleased: {
                if (dock.resizeLevel>=0 && !dock.host.locked) dock.host.adjust({dockSize:+dock.resizeLevel.toFixed(3)})
                dock.resizeLevel=-1
            }
            onCanceled: dock.resizeLevel=-1
            Rectangle {
                anchors.centerIn: parent; width: dock.vertical ? parent.width*.64 : 1
                height: dock.vertical ? 1 : parent.height*.64
                color: Qt.alpha(dock.ink,handle.containsMouse ? .82 : .35)
                // Follow the last icon's displacement without moving the drag target.
                transform: Translate { x: dock.vertical ? 0 : dock.spread; y: dock.vertical ? dock.spread : 0 }
            }
        }
        FolderListModel {
            id: trash
            readonly property bool populated: count>0 && String(get(0,"filePath")).startsWith(filesPath+"/")
            readonly property string filesPath: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME")+"/.local/share")+"/Trash/files"
            folder: dock.fileSlots.includes("dockTrash") && dock.visible ? "file://"+filesPath : ""
            showHidden: true
        }
        Repeater {
            model: dock.fileSlots
            MouseArea {
                id: fileIcon
                required property int index
                required property string modelData
                readonly property bool isTrash: modelData==="dockTrash"
                readonly property string menuId: "file:"+modelData
                readonly property int offset: handle.offset+16+index*dock.slot
                x: dock.vertical ? 6 : offset; y: dock.vertical ? offset : 6
                width: dock.slot; height: width; hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                Accessible.name: isTrash ? dock.label("Trash") : dock.label("Downloads")
                CoveUi.FileSymbol {
                    anchors.centerIn: parent; width: dock.iconSize; height: width; trash: fileIcon.isTrash; full: fileIcon.isTrash && trash.populated
                    transform: Translate { x: dock.vertical ? 0 : dock.spread; y: dock.vertical ? dock.spread : 0 }
                    scale: drop.containsDrag ? 1.2 : (fileIcon.containsMouse || dock.contextId===fileIcon.menuId) ? 1+.25*dock.zoom : 1
                    Behavior on scale { NumberAnimation { duration: dock.duration } }
                    Rectangle {
                        visible: fileIcon.isTrash && trash.populated
                        x: parent.width-width+4; y: -3
                        width: Math.max(height,trashCount.implicitWidth+8)
                        height: 17; radius: 9; color: "#4b647e"
                        CoveUi.Ink {
                            id: trashCount
                            anchors.centerIn: parent
                            color: "white"; font.pixelSize: 10; font.weight: Font.DemiBold
                            text: trash.count>99 ? "99+" : String(trash.count)
                        }
                    }
                }
                DropArea {
                    id: drop; anchors.fill: parent; enabled: fileIcon.isTrash
                    onDropped: event=>{
                        if (!dock.host.locked && event.hasUrls) stack.acceptFiles(event.urls)
                    }
                }
                onClicked: event=>{
                    if (dock.host.locked) return
                    if (event.button===Qt.RightButton) {
                        dock.contextId=dock.contextId===menuId ? "" : menuId
                        commands.contentY=0
                    } else if (isTrash) dock.openTrash()
                    else if (dock.contextId==="cove-downloads") dock.contextId=""
                    else { stack.open(); dock.contextId="cove-downloads" }
                }
            }
        }
        // Only bridge the gap to a real preview. Ordinary labels remain click-through.
        Item {
            id: bridge
            visible: !!hint.client
            x: hint.x-(dock.vertical && !dock.trailing ? 12 : 0)
            y: hint.y-(!dock.vertical && !dock.trailing ? 12 : 0)
            width: hint.width+(dock.vertical ? 12 : 0)
            height: hint.height+(dock.vertical ? 0 : 12)
            HoverHandler { id: previewHover }
        }
        Rectangle {
            id: hint
            readonly property int index: Model.iconIndex(dock.items,dock.labelId)
            readonly property real reach: visible ? dock.slotReach(index) : 0
            readonly property real offset: visible ? dock.slotCenter(index) : 0
            visible: index>=0 && !dock.contextId && !track.dragging && dock.up
            readonly property var sample: dock.items[index]?.windows[0]
            readonly property var client: visible && sample && dock.visible && dock.previewsAllowed ?
                dock.clients.find(t=>t.address===sample?.address) : null
            width: client ? 188 : Math.min(174,label.implicitWidth+22); height: client ? player ? 166 : 134 : 29; radius: 12
            Loader {
                active: !!hint.client
                x: 8; y: 7; width: 172; height: 98
                sourceComponent: Item {
                    ScreencopyView {
                        id: snap; anchors.centerIn: parent
                        readonly property real ratio: sourceSize.width/Math.max(1,sourceSize.height) || 1.6
                        width: Math.min(parent.width,parent.height*ratio); height: width/ratio
                        visible: !!captureSource && hasContent
                        captureSource: dock.previewsAllowed ? hint.client?.wayland || null : null
                        paintCursor: false; live: dock.previewHeld && dock.previewsAllowed
                    }
                    CoveUi.AppTile {
                        anchors.centerIn: parent; visible: !snap.visible; width: 54
                        icon: dock.items[hint.index]?.icon || ""; name: dock.items[hint.index]?.name || ""
                    }
                }
            }
            readonly property var player: {
                if (!client) return null
                const app=dock.items[index]
                const keys=[app?.entry?.id,app?.id,client.wayland?.appId].filter(Boolean).map(s=>s.toLowerCase().replace(/\.desktop$/,""))
                const matches=Mpris.players.values.filter(p=>keys.includes(String(p.desktopEntry || p.identity).toLowerCase().replace(/\.desktop$/,"")))
                return matches.length===1 ? matches[0] : null
            }
            MouseArea {
                id: gesture
                enabled: !!hint.client
                width: parent.width; height: 134
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                property point origin
                property string address
                property bool dragged: false
                readonly property int space: hint.client?.workspace?.id || 0
                readonly property int destination: !dragged || space<1 || !containsMouse ? 0 :
                    mouseX<width*.38 && space>1 ? space-1 : mouseX>width*.62 ? space+1 : 0
                onPressed: mouse=>{
                    origin=Qt.point(mouse.x,mouse.y)
                    address=hint.client.address
                    dragged=false
                }
                onPositionChanged: mouse=>{
                    if (pressed && Math.hypot(mouse.x-origin.x,mouse.y-origin.y)>9) dragged=true
                }
                onReleased: mouse=>{
                    if (!containsMouse || hint.client?.address!==address || !dock.previewsAllowed) return
                    if (!dragged) dock.host.activate([hint.sample])
                    else if (destination) dock.host.moveWindow(hint.client,destination)
                    else return
                    dock.labelId=""
                }
                Rectangle {
                    anchors.fill: parent; radius: 12; color: "#db14151b"
                    visible: gesture.pressed && gesture.dragged
                    Row {
                        anchors.centerIn: parent; spacing: 26
                        Repeater {
                            model: [gesture.space-1,gesture.space+1]
                            Rectangle {
                                required property int modelData
                                width: 66; height: 74; radius: 13
                                visible: modelData>0 && gesture.space>0
                                color: gesture.destination===modelData ? "#147ffa" : "#32ffffff"
                                CoveUi.Ink { anchors.centerIn: parent; color: "white"; text: qsTr("Desk %1").arg(parent.modelData) }
                            }
                        }
                    }
                }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter; y: 133; spacing: 6
                visible: !!hint.player
                CoveUi.CoveButton { ink: dock.ink; text: "◀◀"; Accessible.name: qsTr("Previous"); enabled: !!hint.player?.canGoPrevious; onClicked: hint.player?.previous() }
                CoveUi.CoveButton { ink: dock.ink; text: hint.player?.isPlaying ? "Ⅱ" : "▶"; Accessible.name: qsTr("Play or pause"); enabled: !!hint.player?.canTogglePlaying; onClicked: hint.player?.togglePlaying() }
                CoveUi.CoveButton { ink: dock.ink; text: "▶▶"; Accessible.name: qsTr("Next"); enabled: !!hint.player?.canGoNext; onClicked: hint.player?.next() }
            }
            color: dock.dark ? "#e839393e" : "#f2fafafa"
            border.color: dock.dark ? "#38ffffff" : "#20000000"
            x: dock.vertical ? (dock.trailing ? -width-9-reach : shelf.width+9+reach) :
               Math.max(3-shelf.x,Math.min(dock.width-shelf.x-width-3,offset-width/2))
            y: dock.vertical ? Math.max(3-shelf.y,Math.min(dock.height-shelf.y-height-3,offset-height/2)) :
               (dock.trailing ? -height-9-reach : shelf.height+9+reach)
            CoveUi.Ink {
                id: label
                anchors.horizontalCenter: parent.horizontalCenter; y: hint.client ? 105 : 0; height: 29
                width: Math.min(152,implicitWidth)
                font.weight: Font.Medium
                color: dock.ink
                text: (hint.sample?.minimized ? "◇  " : "")+(hint.client && hint.sample ? hint.sample.title : dock.items[hint.index]?.name || "")
            }
        }
    }
    FileStack {
        id: stack; dock: shelf.owner
        HoverHandler { id: stackHover }
        visible: dock.contextId==="cove-downloads" || dock.contextId==="cove-trash"
        x: dock.vertical ? (dock.trailing ? shelf.x-width-8 : shelf.x+shelf.width+8) : Math.max(0,shelf.x+shelf.width-width)
        y: dock.vertical ? Math.max(0,shelf.y+shelf.height-height) : dock.trailing ? shelf.y-height-9 : shelf.y+shelf.height+9
    }
    CoveUi.CoveButton {
        id: undo
        visible: !!dock.arrangement.undoChange && !dock.contextId
        anchors.horizontalCenter: parent.horizontalCenter
        y: dock.vertical ? 8 : dock.trailing ? parent.height-dock.thickness-height-30 : dock.thickness+30
        text: dock.label("Removed from Dock  ·  Undo")
        height: 34; radius: 15; ink: dock.ink; fill: dock.dark ? "#36363c" : "#f7f7fa"
        readonly property bool holding: visible && (hovered || down || visualFocus)
        onHoldingChanged: dock.arrangement?.holdUndo(undo,holding)
        Component.onDestruction: dock.arrangement?.holdUndo(undo,false)
        onClicked: dock.arrangement.undo()
    }
    property bool arrangeMenu: false
    function menuActions(item) {
        if (!item) return []
        if (item.fileKey) {
            const actions=item.fileKey==="dockTrash" ? [
                {label:dock.label("Open Trash"),openTrash:true},
                {label:dock.label("Empty Trash…"),emptyTrash:true}
            ] : [{label:dock.label("Show Downloads"),downloads:true}]
            actions.push({label:dock.label("Remove from Dock"),removeFile:true,group:true},
                         {label:dock.label("Desktop & Dock Settings…"),settings:true})
            return actions
        }
        if (item.id==="cove-launchpad") return [
            {label:dock.label("Show Apps"),apps:true},
            {label:dock.label("Desktop & Dock Settings…"),settings:true}]
        const rows=[]
        if (arrangeMenu && item.windows.length) {
            rows.push({label:dock.label("‹  Back"),submenu:true})
            const labels=[dock.label("Left Half"),dock.label("Right Half"),dock.label("Top Left"),dock.label("Top Right"),dock.label("Bottom Left"),dock.label("Bottom Right"),dock.label("Full Screen")]
            const positions=["left","right","tl","tr","bl","br","full"]
            positions.forEach((action,i)=>rows.push({label:labels[i],group:i===0,arrange:action}))
            if (host.newDesktop>0) rows.push({label:dock.label("Full Screen on New Desktop"),arrange:"space"})
            return rows
        }
        for (const w of item.windows) rows.push({label:(w.active ? "✓  " : w.minimized ? "◇  " : "")+(w.title || item.name),window:w})
        if (item.windows.length) rows.push({label:dock.label("Show All Windows"),overview:true,group:true})
        const source=item.windows[0]?.app || item.entry
        const actions=source?.actions || []
        if (source) {
            const fresh=actions.find(a=>/^(new[-_]?window|newwindow)$/i.test(a.id))
            rows.push({label:dock.label("New Window"),group:true,launch:fresh || source})
            for (const a of actions) {
                if (a===fresh || /^(quit|exit)$/i.test(a.id)) continue
                rows.push({label:a.name,launch:a})
            }
        }
        if (item.windows.length) {
            const w=item.windows[0]
            rows.push({label:w.minimized ? dock.label("Restore") : dock.label("Minimize"),group:true,task:{action:w.minimized ? "restore" : "minimize",address:w.address}})
        }
        if (item.windows.length && !item.windows[0].minimized) {
            rows.push({label:dock.label("Zoom"),arrange:"zoom"})
            rows.push({label:dock.label("Arrange Window  ›"),submenu:true})
        }
        if (item.entry) rows.push({label:pins.includes(item.id) ? dock.label("Remove from Dock") : dock.label("Keep in Dock"),pin:true,group:true})
        if (item.windows.length) rows.push({label:item.appKey ? dock.label("Close Window") : dock.label("Quit"),quit:true,group:true,
            nativeQuit: !item.appKey && actions.find(a=>/^(quit|exit)$/i.test(a.id))})
        return rows
    }
    function choose(item,row) {
        if (!item || host.locked) return
        if (row.submenu) { arrangeMenu=!arrangeMenu; commands.contentY=0; return }
        if (row.quit) {
            // Resolve the target while the menu still owns its selection.
            // Use Omarchy's address-specific close dispatcher for both
            // Wayland and XWayland. Never fall back to the focused window.
            const ids=new Set(item.windows.map(Windows.address))
            const targets=clients.filter(t=>ids.has(Windows.address(t)) && Windows.selector(t))
            if (targets.length && row.nativeQuit) row.nativeQuit.execute()
            else for (const t of targets)
                Quickshell.execDetached(["hyprctl","dispatch","hl.dsp.window.close({ "+Windows.selector(t)+" })"])
            contextId=""
            return
        }
        contextId=""
        if (row.removeFile) host.adjust({[item.fileKey]:false})
        else if (row.openTrash) openTrash()
        else if (row.emptyTrash) stack.askEmpty()
        else if (row.downloads) { stack.open(); contextId="cove-downloads" }
        else if (row.apps) host.toggleApps()
        else if (row.settings) Quickshell.execDetached(["omarchy-shell","coveSettings","show","dock"])
        else if (row.overview) host.showOverview(item.appKey || item.id)
        else if (row.arrange) {
            const t=Hyprland.toplevels.values.find(t=>t.address===item.windows[0]?.address)
            if (row.arrange==="space") { host.fullDesktop(t); return }
            const target=Quickshell.screens.find(s=>s.name===t?.monitor?.name)
            for (const command of Windows.commands(t,row.arrange,target)) Hyprland.dispatch(command)
        }
        else if (row.window) {
            if (row.window.minimized) animate(item,{action:"restore",address:row.window.address})
            else host.activate([row.window])
        } else if (row.launch) row.launch.execute()
        else if (row.task) animate(item,row.task)
        else if (row.pin) {
            if (pins.includes(item.id)) arrangement.commit(Model.removal(items.map(i=>i.id),pins,Model.iconIndex(items,item.id)))
            else arrangement.togglePin(item.id)
        }
    }
    Rectangle {
        id: menu
        property int cursor: -1
        onRowsChanged: cursor=-1
        readonly property int fileIndex: dock.fileMenu ? dock.fileSlots.indexOf(dock.contextId.slice(5)) : -1
        readonly property var selected: fileIndex>=0 ? {fileKey:dock.fileSlots[fileIndex]} : dock.items.find(r=>r.id===dock.contextId)
        readonly property var rows: dock.menuActions(selected)
        readonly property int selectedIndex: Model.iconIndex(dock.items,dock.contextId)
        readonly property real offset: !visible ? 0 : fileIndex>=0 ? handle.offset+16+(fileIndex+.5)*dock.slot : dock.slotCenter(selectedIndex)
        readonly property int reach: !visible ? 0 : fileIndex>=0 ? 8 : 6 + Math.ceil(dock.slotReach(selectedIndex))
        visible: !!selected && !!rows.length
        color: Qt.alpha(dock.dark ? "#2a2a31" : "#f7f7fa",dock.studio.solid || dock.studio.contrast || dock.host.blurAvailable===false ? 1 : .48+.0046*(dock.studio.panelGlass ?? 65))
        border.color: dock.dark ? "#55ffffff" : "#30000000"; radius: 15
        readonly property int rowHeight: 34
        width: Math.min(246,parent.width-(dock.vertical ? dock.thickness+reach+6 : 0))
        height: Math.min(11,rows.length,Math.max(1,Math.floor((parent.height-(dock.vertical ? 0 : dock.thickness+reach+6)-12)/rowHeight)))*rowHeight+12
        x: dock.vertical ? (dock.trailing ? shelf.x-width-reach : shelf.x+shelf.width+reach) : Math.min(parent.width-width,Math.max(0,shelf.x+offset-width/2))
        y: dock.vertical ? Math.max(0,Math.min(parent.height-height,shelf.y+offset-height/2)) : (dock.trailing ? shelf.y-height-reach : shelf.y+shelf.height+reach)
        HoverHandler { id: menuHover; onHoveredChanged: if (!hovered) menuTimeout.restart() }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        Flickable {
            id: commands
            anchors.fill: parent; anchors.margins: 6
            clip: true; contentHeight: entries.implicitHeight
            onContentHeightChanged: contentY=0
            CoveUi.RowScroll { view: commands; step: menu.rowHeight; duration: dock.timing(dock.studio.waveMs ?? 130) }
            onMovementEnded: contentY=Math.round(contentY/menu.rowHeight)*menu.rowHeight
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: entries; width: parent.width
                Repeater {
                    model: menu.rows
                    Item {
                        id: option
                        required property var modelData
                        required property int index
                        readonly property int gap: index>0 && modelData.group ? 5 : 0
                        width: entries.width; height: menu.rowHeight
                        Rectangle { visible: option.gap>0; x: 8; width: parent.width-16; height: 1; y: 1; color: Qt.alpha(dock.ink,0.16) }
                        CoveUi.CoveButton {
                            id: btn
                            width: parent.width; height: 29; y: 3; radius: 7
                            Accessible.name: option.modelData.label
                            readonly property bool highlighted: menu.cursor<0 ? hovered : menu.cursor===option.index
                            onHoveredChanged: if (hovered) menu.cursor=-1
                            fill: highlighted ? "#1574e8" : "transparent"
                            contentItem: CoveUi.Ink {
                                leftPadding: 10; rightPadding: 8
                                text: option.modelData.label || ""
                                color: btn.highlighted ? "white" : dock.ink
                            }
                            onClicked: dock.choose(menu.selected,option.modelData)
                        }
                    }
                }
            }
        }
    }
}
