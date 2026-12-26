pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: icon
    property bool trash: false
    property bool full: false
    onFullChanged: drawing.requestPaint()
    onTrashChanged: drawing.requestPaint()
    Canvas {
        id: drawing
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const c=getContext("2d")
            c.reset(); c.scale(width/48,height/48)
            const g=c.createLinearGradient(0,4,0,45)
            c.lineWidth=1.2; c.strokeStyle="#afffffff"
            if (icon.trash) {
                g.addColorStop(0,"#fbfeff"); g.addColorStop(1,"#b7bfc9")
                c.fillStyle=g; c.beginPath()
                c.moveTo(7,8); c.lineTo(11,41); c.quadraticCurveTo(24,47,37,41)
                c.lineTo(41,8); c.closePath(); c.fill(); c.stroke()
                c.fillStyle="#8994a1"; c.beginPath(); c.ellipse(7,4,34,8); c.fill(); c.stroke()
                if (icon.full) {
                    c.lineWidth=.8; c.strokeStyle="#8093a8"
                    c.fillStyle="#f5f8ff"; c.beginPath()
                    c.moveTo(10,8); c.lineTo(14,1); c.lineTo(22,4); c.lineTo(31,.5)
                    c.lineTo(38,7); c.lineTo(33,10); c.lineTo(18,11); c.closePath(); c.fill(); c.stroke()
                    c.fillStyle="#a5bbd2"; c.beginPath()
                    c.moveTo(14,1); c.lineTo(22,4); c.lineTo(25,10); c.closePath(); c.fill()
                    c.moveTo(31,1); c.lineTo(33,10); c.lineTo(26,7); c.closePath(); c.fill()
                }
                c.strokeStyle="#5582909f"
                for(let x=14;x<=34;x+=5) { c.beginPath(); c.moveTo(x,15); c.lineTo(24+(x-24)*.8,39); c.stroke() }
            } else {
                c.fillStyle="#249ce7"; c.beginPath(); c.roundedRect(2,7,22,22,4,4); c.fill()
                c.beginPath(); c.roundedRect(3,12,42,29,4,4); c.fill()
                c.fillStyle="#edf7ff"; c.fillRect(6,14,36,22)
                g.addColorStop(0,"#b9eeff"); g.addColorStop(1,"#249ef0")
                c.fillStyle=g; c.beginPath(); c.roundedRect(1,17,46,26,5,5); c.fill(); c.stroke()
                c.strokeStyle="#176693"; c.lineWidth=2; c.lineCap="round"
                c.beginPath(); c.moveTo(24,23); c.lineTo(24,36); c.moveTo(18,30); c.lineTo(24,36); c.lineTo(30,30); c.stroke()
            }
        }
    }
}
