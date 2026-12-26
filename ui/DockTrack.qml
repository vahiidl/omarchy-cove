pragma ComponentBehavior: Bound
import QtQuick
import "DockModel.js" as Model

// A single grab survives delegate replacement when window state changes.
MouseArea {
    id: track
    required property bool vertical
    required property int slot
    required property var items
    required property var pins
    required property bool busy
    signal activate(var item, int button, bool fresh)
    signal reorder(var change)
    readonly property int extra: 36
    anchors.fill: parent
    anchors.margins: -extra
    hoverEnabled: true
    preventStealing: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    property int sourceIndex: -1
    property int targetIndex: -1
    property point origin
    property string snapshot: ""
    property bool dragging: false
    property bool trailing: true
    readonly property bool removing: dragging && pins.includes(ids[sourceIndex]) &&
        (trailing ? across < -52 : across > slot+64)
    readonly property real along: (vertical ? mouseY : mouseX)-extra
    readonly property real across: (vertical ? mouseX : mouseY)-extra
    readonly property var ids: items.map(item=>item.id)
    readonly property string revision: JSON.stringify([vertical,slot,ids,pins])
    readonly property var preview: dragging ? Model.move(ids,sourceIndex,targetIndex) : []
    onRevisionChanged: cancelGesture()
    onCanceled: cancelGesture()
    onVisibleChanged: if (!visible) cancelGesture()
    function cancelGesture() {
        dragging = false
        sourceIndex = -1
        targetIndex = -1
    }
    function indexAt(event) {
        return Model.slotAt((vertical ? event.y : event.x)-extra,slot,items.length)
    }
    function overApps(event) {
        const pos=(vertical ? event.y : event.x)-extra
        return pos>=10 && pos<10+items.length*slot
    }
    onPressed: event=>{
        cancelGesture()
        // The extra margin is for dragging. Never clamp a press on a
        // separator, file tile or empty shelf to the nearest application.
        if (!overApps(event)) { event.accepted=false; return }
        if (pressedButtons!==event.button || !items.length) return
        origin = Qt.point(event.x,event.y)
        snapshot = revision
        sourceIndex = targetIndex = indexAt(event)
    }
    onPositionChanged: event=>{
        if (sourceIndex<0 || pressedButtons!==Qt.LeftButton || busy) return
        if (!dragging && Math.hypot(event.x-origin.x,event.y-origin.y)<Math.min(8,slot/3)) return
        targetIndex = indexAt(event)
        dragging = true
    }
    onReleased: event=>{
        const from = sourceIndex
        const moved = dragging
        const item = items[from]
        const remove=removing
        cancelGesture()
        if (!item || snapshot!==revision) return
        if (remove && !busy) {
            reorder(Model.removal(ids,pins,from))
            return
        }
        if (!contains(Qt.point(event.x,event.y))) return
        const to = indexAt(event)
        if (moved) {
            if (busy) return
            const change = Model.drop(ids,pins,from,to,!!item.entry)
            if (change) reorder(change)
        } else if (from===to && overApps(event)) {
            activate(item,event.button,event.button===Qt.MiddleButton || (event.modifiers & Qt.ShiftModifier)!==0)
        }
    }
}
