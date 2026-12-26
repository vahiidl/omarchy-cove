pragma ComponentBehavior: Bound
import QtQuick

// Wheel notches move a whole row. A trackpad can move freely until it stops.
WheelHandler {
    id: handler
    required property Flickable view
    required property int step
    property int duration: 145
    target: null
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    readonly property real limit: Math.max(0, view.contentHeight-view.height)
    property real remainder: 0
    function moveTo(offset) {
        const bounded=Math.min(limit,Math.max(0,offset))
        shift.stop()
        shift.to=view.originY+bounded
        if (!duration) view.contentY=shift.to
        else shift.start()
    }
    function settle() {
        if (view.moving || shift.running) return
        const pos=view.contentY-view.originY
        const aligned=Math.min(limit,Math.max(0,Math.round(pos/step)*step))
        if (Math.abs(pos-aligned)>0.01) moveTo(aligned)
    }
    function reset() { shift.stop(); idle.stop(); remainder=0 }
    onWheel: event=>{
        if (!event.pixelDelta.y && !event.angleDelta.y) return
        event.accepted=true
        view.cancelFlick()
        const pos=view.contentY-view.originY
        if (event.pixelDelta.y && (event.phase!==Qt.NoScrollPhase || !event.angleDelta.y)) {
            shift.stop()
            view.contentY=view.originY+Math.min(limit,Math.max(0,pos-event.pixelDelta.y))
        } else {
            remainder-=event.angleDelta.y/120
            const steps=Math.trunc(remainder)
            if (steps) {
                remainder-=steps
                const base=shift.running ? shift.to-view.originY : pos
                moveTo((Math.round(base/step)+steps)*step)
            }
        }
        idle.restart()
    }
    property Timer idle: Timer {
        interval: 115
        onTriggered: { handler.remainder=0; handler.settle() }
    }
    property NumberAnimation shift: NumberAnimation {
        target: handler.view; property: "contentY"; duration: handler.duration
        easing.type: Easing.OutCubic
    }
    property Connections listener: Connections {
        target: handler.view
        function onMovementStarted() { handler.reset() }
        function onMovementEnded() { handler.settle() }
        function onContentHeightChanged() { handler.reset(); handler.idle.restart() }
    }
}
