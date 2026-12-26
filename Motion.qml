pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import "ui" as CoveUi

// A one-frame, input-transparent overlay. No persistent screenshots or polling.
PanelWindow {
    id: motion
    required property var dock
    screen: dock.screen
    visible: !!request && !dock.host.locked
    color: "transparent"
    mask: Region {}
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.namespace: "cove-motion"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    property var request: null
    property var source: null
    property real progress: 0
    property bool launched: false
    readonly property bool reverse: request?.action==="restore"
    readonly property var destination: request ? dock.destination(request.appId) : ({x:0,y:0})
    function start(task,item) {
        const w=Hyprland.toplevels.values.find(t=>t.address===task.address)
        const box=w?.lastIpcObject
        if (!dock.previewsAllowed || !w?.wayland || !box?.at || !box?.size || !dock.timing(dock.studio.motionMs ?? 265) || dock.options.animations===false ||
            (task.action!=="restore" && w.monitor!==dock.monitor)) { dock.perform(task); return }
        if (request) finish()
        const old=dock.rects[task.address]
        const rect=task.action==="restore" && old ? old :
            {x:box.at[0]-screen.x,y:box.at[1]-screen.y,w:box.size[0],h:box.size[1]}
        if (task.action==="minimize") dock.rects[task.address]=rect
        else delete dock.rects[task.address]
        progress=task.action==="restore" ? 1 : 0
        launched=false
        request={action:task.action,address:task.address,rect:rect,appId:item.id,icon:item.icon,name:item.name}
        timeout.restart()
        source=w.wayland
    }
    function play() {
        if (!request || launched) return
        timeout.stop()
        launched=true
        if (!reverse) dock.perform(request)
        travel.to=reverse ? 0 : 1
        travel.start()
    }
    function finish() {
        const pending=request
        const send=reverse || !launched
        timeout.stop()
        request=null
        source=null
        travel.stop()
        if (pending && send && !dock.host.locked) dock.perform(pending)
    }
    Connections {
        target: motion.dock
        function onPreviewsAllowedChanged() { if (!motion.dock.previewsAllowed && motion.request) motion.finish() }
    }
    onVisibleChanged: if (!visible && request && dock.host.locked) finish()
    Timer { id: timeout; interval: 80; onTriggered: motion.play() }
    NumberAnimation {
        id: travel; target: motion; property: "progress"
        duration: motion.dock.timing(motion.dock.studio.motionMs ?? 265)
        easing.type: Easing.InOutCubic
        onFinished: motion.finish()
    }
    Item {
        id: frame
        readonly property real t: motion.progress
        readonly property var rect: motion.request?.rect || ({x:0,y:0,w:1,h:1})
        // Reach the tile while still visible. Only the last part dissolves
        // into the icon. Restore follows the same path in reverse.
        readonly property real slide: Math.min(1,t/0.93)
        readonly property real lead: slide+0.20*Math.sin(slide*Math.PI)
        readonly property real pinch: motion.dock.vertical ? slide : lead
        readonly property real rise: motion.dock.vertical ? lead : slide
        readonly property real endSize: motion.dock.iconSize
        width: Math.max(1,rect.w*(1-pinch)+endSize*pinch)
        height: Math.max(1,rect.h*(1-rise)+endSize*rise)
        x: (rect.x+rect.w/2)*(1-pinch)+motion.destination.x*pinch-width/2
        y: (rect.y+rect.h/2)*(1-rise)+motion.destination.y*rise-height/2
        opacity: !motion.launched ? 0 : Math.min(1,(1-t)*11)
        clip: true
        Rectangle {
            anchors.fill: parent; radius: Math.min(16,height/4); color: "#b541424b"
            visible: !still.hasContent
            border.color: "#88ffffff"
            CoveUi.AppTile {
                anchors.centerIn: parent
                width: Math.min(110,parent.width,parent.height)
                options: motion.dock.options
                icon: motion.request?.icon || ""
                name: motion.request?.name || ""
            }
        }
        ScreencopyView {
            id: still
            anchors.fill: parent
            live: false; paintCursor: false
            captureSource: motion.dock.previewsAllowed ? motion.source : null
            onHasContentChanged: if (hasContent) Qt.callLater(motion.play)
        }
    }
}
