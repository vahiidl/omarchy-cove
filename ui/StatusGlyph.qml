import QtQuick

// A small, shared drawing surface for the bar, Settings and design lab.
// Coordinates are in a 28 × 20 box. Repaint only when the symbol changes.
Item {
    id: glyph
    required property string symbol
    required property color ink
    property real level: 1
    property bool charging: false
    implicitWidth: 28
    implicitHeight: 20
    onSymbolChanged: art.requestPaint()
    onInkChanged: art.requestPaint()
    onLevelChanged: art.requestPaint()
    onChargingChanged: art.requestPaint()

    Canvas {
        id: art
        anchors.centerIn: parent
        width: glyph.width
        height: glyph.height
        antialiasing: true
        onPaint: {
            const c = getContext("2d")
            c.reset()
            c.scale(width/28, height/20)
            c.fillStyle = c.strokeStyle = glyph.ink
            c.lineJoin = c.lineCap = "round"
            c.lineWidth = 1.8
            const level = Math.min(1, Math.max(0, glyph.level))
            function box(x,y,w,h,r,outline) {
                c.beginPath()
                c.roundedRect(x,y,w,h,r,r)
                if (outline) c.stroke()
                else c.fill()
            }
            function arc(x,y,r,start=0,end=Math.PI*2) {
                c.beginPath()
                c.arc(x,y,r,start,end)
                c.stroke()
            }
            function path(points,fill=false) {
                c.beginPath()
                c.moveTo(points[0],points[1])
                for (let i=2;i<points.length;i+=2) c.lineTo(points[i],points[i+1])
                if (fill) c.fill()
                else c.stroke()
            }
            function cut(draw) {
                c.globalCompositeOperation="destination-out"
                draw()
                c.globalCompositeOperation="source-over"
            }
            switch (glyph.symbol) {
            case "cloud":
                c.beginPath()
                c.moveTo(8,16)
                c.bezierCurveTo(2,16,2,8,7.5,8)
                c.bezierCurveTo(9,1,19,1,20.5,8)
                c.bezierCurveTo(26,8,26,16,20,16)
                c.closePath()
                c.fill()
                break
            case "sun":
                c.lineWidth=1.65
                arc(14,10,4)
                c.save()
                c.translate(14,10)
                for (let n=0;n<8;n++) {
                    path([0,6.65,0,8.4])
                    c.rotate(Math.PI/4)
                }
                c.restore()
                break
            case "moon":
                c.beginPath()
                c.arc(14,10,8,0,2*Math.PI)
                c.fill()
                cut(()=>{c.beginPath(); c.arc(17.5,6.7,7.4,0,2*Math.PI); c.fill()})
                break
            case "mic":
            case "micMuted":
                box(10.9,1,6.2,11.8,3.1,false)
                arc(14,9.8,5.9,0,Math.PI)
                path([14,16,14,18.3,11.6,18.3,16.4,18.3])
                if (glyph.symbol==="micMuted") {
                    c.lineWidth=4
                    cut(()=>path([6,2,22,18]))
                    c.lineWidth=1.9
                    path([6,2,22,18])
                }
                break
            case "camera":
                box(4.5,5,19,12.7,3,false)
                box(9.2,2.4,9.6,7,2.3,false)
                c.lineWidth=1.6
                cut(()=>arc(14,11,3.6))
                break
            case "note":
                path([12,14,12,4,21,2.5,21,12])
                path([12,5.5,21,4])
                box(6,12.3,6.9,5.2,2.6,false)
                box(15,10.7,6.9,5.2,2.6,false)
                break
            case "play":
                path([9,2.4,21,10,9,17.6],true)
                break
            case "pause":
                box(8.5,3,4,14,1.3,false)
                box(15.5,3,4,14,1.3,false)
                break
            case "next":
            case "previous":
                if (glyph.symbol==="previous") { c.translate(28,0); c.scale(-1,1) }
                path([5.5,4,14.4,10,5.5,16],true)
                path([14,4,22.9,10,14,16],true)
                break
            case "record":
            case "stop":
                c.lineWidth=1.5
                arc(14,10,7.8)
                if (glyph.symbol==="stop") box(10.6,6.6,6.8,6.8,1.3,false)
                else {
                    c.beginPath()
                    c.arc(14,10,4.5,0,Math.PI*2)
                    c.fill()
                }
                break
            case "reminder":
                c.lineWidth=1.55
                c.beginPath()
                c.moveTo(7.5,14)
                c.bezierCurveTo(11,10,7,3.8,14,3.8)
                c.bezierCurveTo(21,3.8,17,10,20.5,14)
                c.closePath()
                c.stroke()
                path([14,2.1,14,3.6])
                arc(14,15.4,2,0.55,Math.PI-0.55)
                break
            case "clipboard":
                c.lineWidth=1.45
                box(7.9,3.7,12.2,14,2.1,true)
                box(10.6,1.5,6.8,4.5,1.65,false)
                path([11,9,17,9])
                path([11,12.6,15,12.6])
                break
            case "appearance":
                c.lineWidth=1.5
                arc(14,10,7.5)
                c.beginPath()
                c.arc(14,10,7.4,Math.PI/2,Math.PI*1.5)
                c.fill()
                break
            case "energy":
                path([15.7,1.3,7.6,11.3,13.1,11.3,11.7,18.9,20.5,8,14.9,8],true)
                break
            case "expand":
            case "collapse":
                c.lineWidth=2.2
                path(glyph.symbol==="expand" ? [16.5,4.5,11,10,16.5,15.5] : [11.5,4.5,17,10,11.5,15.5])
                break
            case "controls":
                c.lineWidth=1.85
                box(6.9,3.1,14.2,5.2,2.6,true)
                box(8.75,3.9,3.6,3.6,1.8,false)
                box(6,10.8,16,7,3.5,false)
                cut(()=>box(15.7,12.25,4.1,4.1,2.05,false))
                break
            case "settings":
                c.save()
                c.translate(14,10)
                c.lineWidth=3.0
                arc(0,0,4.95)
                for (let i=0;i<8;i++) {
                    path([0,5.5,0,6.65])
                    c.rotate(Math.PI/4)
                }
                c.restore()
                break
            case "wifi":
                c.lineWidth=2.45
                for (let i=0;i<2;i++) {
                    c.globalAlpha = level > (i===0 ? 0.55 : 0.23) ? 1 : 0.34
                    arc(14,16.3,11.35-4.3*i, -2.29,-0.85)
                }
                c.globalAlpha = level > 0 ? 1 : 0.34
                c.beginPath()
                c.moveTo(14,16.3)
                c.arc(14,16.3,4,-2.32,-0.82)
                c.fill()
                if (glyph.level < 0) {
                    c.globalAlpha=1
                    path([7,3,21,17])
                }
                break
            case "wired":
                c.lineWidth=1.95
                box(6,3.3,16,13.4,2.4,true)
                box(10,2.8,8,3.6,1.2,false)
                for (let x=10;x<=18;x+=4) path([x,12.25,x,16.1])
                break
            case "battery":
                c.lineWidth=1.15
                c.globalAlpha=0.63
                box(1.7,4.4,21.8,11.2,3.4,true)
                box(25.1,8,1.55,4,0.78,false)
                c.globalAlpha=1
                if (level>0) {
                    if (level<=0.2 && !glyph.charging) c.fillStyle="#ff453a"
                    box(3.1,5.8,Math.max(1.5,19*level),8.4,Math.min(2.1,9.5*level),false)
                }
                if (glyph.charging) {
                    const bolt=[14.8,2.5,8.8,11,13,11,11.1,17.5,17.5,8.7,13.2,8.7,14.8,2.5]
                    c.lineWidth=2.25
                    cut(()=>path(bolt))
                    path(bolt,true)
                }
                break
            case "bluetooth":
                c.globalAlpha=level>0 ? 1 : 0.48
                path([9.5,5.3,18.5,14.1,14,18,14,2,18.5,5.9,9.5,14.7])
                break
            case "display":
                box(5.6,3.6,16.8,11.3,2,true)
                path([14,15,14,17,10.5,17,17.5,17])
                break
            case "sound":
                path([4.5,7.4,8.3,7.4,13.2,3.3,13.2,16.7,8.3,12.6,4.5,12.6],true)
                if (level>0) {
                    for (let i=0;i<3;i++)
                        if (level>i/3) arc(13.6,10,3.4+i*3.2,-0.76,0.76)
                } else {
                    path([17,7.6,22,12.4])
                    path([17,12.4,22,7.6])
                }
                break
            case "clock":
                arc(14,10,7.5)
                path([14,5.3,14,10,17,12])
                break
            }
        }
    }
}
