import QtQuick

// A centered stroke independent of the current font and its line metrics.
Canvas {
    id: mark
    required property color ink
    property real span: 8
    property real weight: 1.55
    implicitWidth: 16
    implicitHeight: 16
    anchors.verticalCenter: parent.verticalCenter
    anchors.right: parent.right
    onInkChanged: requestPaint()
    onSpanChanged: requestPaint()
    onWeightChanged: requestPaint()
    onPaint: {
        const c = getContext("2d")
        c.reset()
        c.strokeStyle = ink
        c.lineWidth = weight
        c.lineCap = "round"
        c.lineJoin = "round"
        c.beginPath()
        c.moveTo((width-span)/2, height/2-span/4)
        c.lineTo(width/2, height/2+span/4)
        c.lineTo((width+span)/2, height/2-span/4)
        c.stroke()
    }
}
