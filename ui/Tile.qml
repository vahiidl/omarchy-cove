import QtQuick

// Original vector glyphs shared by navigation and desktop shortcuts.
Rectangle {
    id: tile
    required property int kind
    required property Preferences prefs
    property int styleIndex: prefs.iconStyle
    property color base: ["#18181d", "#273446", "#818894", "#07aaea", "#87888e", "#8d909b", "#1477e2", "#2d91ec", "#7066d9"][kind]
    property color tint: kind === 6 && prefs.folder ? prefs.colors[prefs.folder] : prefs.accent
    property color tone: styleIndex === 1 ? "#19191c" : styleIndex === 2 ? "#906e737c" : styleIndex === 3 || kind === 6 ? tint : base
    radius: width * 0.26
    border.color: "#32000000"
    gradient: Gradient {
        GradientStop { position: 0; color: Qt.lighter(tile.tone, 1.34) }
        GradientStop { position: 1; color: Qt.darker(tile.tone, 1.12) }
    }
    Canvas {
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        property color tintColor: tile.tint
        onTintColorChanged: requestPaint()
        property int icon: tile.kind
        property int treatment: tile.styleIndex
        onTreatmentChanged: requestPaint()
        onIconChanged: requestPaint()
        onPaint: {
            const c = getContext("2d")
            c.reset()
            c.scale(width / 24, height / 24)
            c.fillStyle = c.strokeStyle = "white"
            c.lineWidth = 1.55
            c.lineCap = "round"
            function dot(x,y,r) {
                c.beginPath()
                c.arc(x,y,r,0,Math.PI*2)
                c.fill()
            }
            function box(x,y,w,h,r) {
                c.beginPath()
                c.roundedRect(x,y,w,h,r,r)
                c.stroke()
            }
            switch (icon) {
            case 0:
                c.beginPath()
                c.arc(12,12,7,0,Math.PI*2)
                c.stroke()
                c.beginPath()
                c.arc(12,12,5,Math.PI/2,1.5*Math.PI)
                c.fill()
                break
            case 1:
                box(4,5,16,12,2)
                c.fillRect(7,14,10,1.5)
                c.fillRect(9,19,6,1)
                break
            case 2:
                box(5,5,14,5,2)
                box(5,14,14,5,2)
                dot(8,7.5,1.3)
                dot(16,16.5,1.3)
                break
            case 3:
                dot(15,8,2.4)
                c.beginPath()
                c.moveTo(3,18)
                c.lineTo(9,9)
                c.lineTo(14,15)
                c.lineTo(17,12)
                c.lineTo(21,18)
                c.fill()
                break
            case 4:
                box(7,3,10,18,5)
                c.fillRect(11,6,2,4)
                break
            case 5:
                box(3,5,18,14,2)
                dot(12,10,2)
                break
            case 6:
                c.fillStyle = "#84ffffff"
                c.fillRect(4,6,7,3)
                c.fillRect(3,8,18,11)
                c.fillStyle = tintColor
                c.fillRect(4,10,16,8)
                break
            case 8:
                box(3,5,18,14,2)
                c.fillRect(4,9,16,1.5)
                dot(6,7,0.8)
                dot(9,7,0.8)
                break
            case 7:
                c.fillStyle = treatment < 2 ? "#ffcc32" : "#b9eaff"
                dot(16,9,4.7)
                c.fillStyle = treatment === 3 ? "#91edff" : "#f7fbff"
                dot(7,14,3.8)
                dot(11,11.6,4.7)
                dot(15,14,3.8)
                c.fillRect(7,14,8,3.8)
                break
            }
        }
    }
}
