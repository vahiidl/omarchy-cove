pragma ComponentBehavior: Bound
import QtQuick

Column {
    id: page
    required property Preferences prefs
    spacing: 10
    component Rule: Rectangle {
        x: 10
        width: parent.width - 20
        height: 1
        color: page.prefs.line
    }
    component Caption: Ink { x: 10; y: 10 }
    component Sample: CoveButton {
        id: sample
        required property int index
        required property string modelData
        required property bool selected
        property int sampleHeight: 44
        height: sampleHeight + 20
        Accessible.name: modelData
        Accessible.checked: selected
        contentItem: Item {
            Rectangle {
                width: parent.width + 6
                height: parent.height - 14
                x: -3
                y: -3
                color: "transparent"
                radius: 8
                visible: sample.selected
                border.width: 3
                border.color: page.prefs.accent
            }
            Ink {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height - 17
                text: sample.modelData
                font.pixelSize: 11
                font.weight: sample.selected ? Font.DemiBold : Font.Normal
                color: sample.selected ? page.prefs.ink : page.prefs.muted
            }
        }
    }
    Rectangle {
        width: parent.width
        height: 310
        color: page.prefs.group
        radius: 12
        Caption { text: qsTr("Appearance") }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 14
            y: 13
            spacing: 14
            Repeater {
                model: [qsTr("Light"), qsTr("Dark"), qsTr("Auto")]
                Sample {
                    id: scheme
                    objectName: "appearance" + index
                    width: Math.min(70, (page.width - 138)/3)
                    selected: page.prefs.autoAppearance ? index===2 : page.prefs.appearance===index
                    onClicked: {
                        page.prefs.autoAppearance=page.prefs.live && index===2
                        const hour=new Date().getHours()
                        page.prefs.appearance=page.prefs.autoAppearance ? Number(hour<7 || hour>=19) : index
                    }
                    Rectangle {
                        width: parent.width
                        height: 44
                        radius: 5
                        color: "#3289ce"
                        clip: true
                        Image { anchors.fill: parent; source: "../assets/previews/lake.jpg"; sourceSize.width: 180; fillMode: Image.PreserveAspectCrop }
                        Rectangle { anchors.fill: parent; color: "#73297ee9" }
                        Repeater {
                            model: scheme.index === 2 ? 2 : 1
                            Item {
                                id: half
                                required property int index
                                readonly property bool night: scheme.index === 1 || index === 1
                                x: index * width
                                width: parent.width / (scheme.index === 2 ? 2 : 1)
                                height: parent.height
                                clip: true
                                Rectangle { anchors.fill: parent; color: half.night ? "#99180f53" : "transparent" }
                                Rectangle {
                                    x: -4
                                    y: 7
                                    width: 43
                                    height: 14
                                    radius: 3
                                    color: half.night ? "#e91e2025" : "#d9ffffff"
                                    Rectangle { x: 7; y: 4; width: 33; height: 5; radius: 2; color: "#007aff" }
                                }
                                Rectangle {
                                    x: parent.width * 0.23
                                    y: 24
                                    width: 55
                                    height: 28
                                    radius: 7
                                    color: half.night ? "#101015" : "#ffffff"
                                    Row {
                                        x: 6
                                        y: 7
                                        spacing: 3
                                        Repeater {
                                            model: ["#ff635c","#ffbe31","#35c74a"]
                                            Rectangle { required property string modelData; width: 6; height: 6; radius: 3; color: modelData }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        Rule { y: 84 }
        Caption { y: 95; text: qsTr("Liquid Glass") }
        Rectangle {
            id: photo
            y: 95
            anchors.right: parent.right
            anchors.rightMargin: 10
            width: Math.min(260, parent.width - 116)
            height: 175
            radius: 15
            color: page.prefs.dark ? "#484849" : "#eae6df"
            Photo {
                width: parent.width
                height: 141
                source: typeof page.prefs.wallpaper==="string" ? "../assets/previews/lake.jpg" : page.prefs.preview
                radius: 15
                roundBottom: false
            }
            component Glass: Rectangle {
                height: 35
                radius: 18
                color: Qt.alpha(page.prefs.panel, 0.34 + 0.63 * page.prefs.glass)
                border.color: "#75ffffff"
                required property int symbol
                Canvas {
                    anchors.fill: parent
                    property color pen: page.prefs.ink
                    onPenChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.reset()
                        ctx.strokeStyle = ctx.fillStyle = pen
                        ctx.lineWidth = 1.7
                        ctx.lineCap = "round"
                        ctx.lineJoin = "round"
                        ctx.beginPath()
                        if (parent.symbol === 0) {
                            ctx.moveTo(15,14)
                            ctx.lineTo(12,14)
                            ctx.lineTo(12,25)
                            ctx.lineTo(25,25)
                            ctx.lineTo(25,14)
                            ctx.lineTo(22,14)
                            ctx.moveTo(18.5,19)
                            ctx.lineTo(18.5,8)
                            ctx.moveTo(15,11.5)
                            ctx.lineTo(18.5,8)
                            ctx.lineTo(22,11.5)
                            ctx.stroke()
                            for (let x=43; x<57; x+=6) {
                                ctx.beginPath()
                                ctx.arc(x,18,1.5,0,Math.PI*2)
                                ctx.fill()
                            }
                        } else if (parent.symbol === 1) {
                            ctx.roundedRect(13,13,12,12,2,2)
                            ctx.moveTo(10,21)
                            ctx.lineTo(9,21)
                            ctx.lineTo(9,9)
                            ctx.lineTo(21,9)
                            ctx.lineTo(21,10)
                            ctx.stroke()
                        } else {
                            ctx.arc(14,16,4.5,0,Math.PI*2)
                            ctx.moveTo(17.5,19.5)
                            ctx.lineTo(21,23)
                            ctx.stroke()
                        }
                    }
                }
                Ink {
                    visible: parent.symbol === 2
                    x: 29
                    height: parent.height
                    text: qsTr("Search")
                    color: page.prefs.ink
                    font.pixelSize: 13
                }
            }
            Row {
                x: 8
                y: 8
                spacing: 7
                Glass { width: 65; symbol: 0 }
                Glass { width: 35; symbol: 1 }
                Glass { width: photo.width - 130; symbol: 2 }
            }
            Ink { x: 15; y: 141; height: 34; text: typeof page.prefs.wallpaper==="string" ? qsTr("Lake") : page.prefs.titles[page.prefs.wallpaper]; font.pixelSize: 14; font.weight: Font.DemiBold }
        }
        Ink { x: photo.x; y: 282; text: "▱"; font.pixelSize: 17; color: page.prefs.muted }
        Adjust {
            objectName: "glass"
            prefs: page.prefs
            x: photo.x + 21
            width: photo.width - 42
            y: 278
            ticks: 2
            Accessible.name: qsTr("Liquid Glass")
            value: prefs.glass
            onMoved: prefs.glass = value
        }
        Ink { x: photo.x + photo.width - 17; y: 282; text: "▰"; font.pixelSize: 17; color: page.prefs.muted }
    }
    Ink { x: 10; height: 34; verticalAlignment: Text.AlignBottom; font.weight: Font.DemiBold; text: qsTr("Theme") }
    Rectangle {
        width: parent.width
        height: 98
        color: page.prefs.group
        radius: 12
        Caption { text: qsTr("Color") }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 10
            y: 10
            spacing: Math.min(11, (page.width - 320) / 9)
            Repeater {
                model: page.prefs.colors
                CoveButton {
                    id: swatch
                    required property int index
                    required property string modelData
                    objectName: "accent" + index
                    width: 24
                    height: width
                    radius: width / 2
                    fill: modelData
                    Accessible.name: index ? page.prefs.names[index] : qsTr("Multicolor")
                    Accessible.checked: !page.prefs.studio.accent && page.prefs.accentIndex === index
                    onClicked: {
                        if (page.prefs.studio.accent) page.prefs.customize("accent","")
                        page.prefs.accentIndex = index
                    }
                    Canvas {
                        visible: swatch.index === 0
                        anchors.fill: parent
                        onPaint: {
                            const c = getContext("2d")
                            for (let i=0; i<72; ++i) {
                                c.beginPath()
                                c.moveTo(12,12)
                                c.arc(12,12,12,i*Math.PI/36,(i+2)*Math.PI/36)
                                c.fillStyle = Qt.hsla(i/72, 0.9, 0.52, 1)
                                c.fill()
                            }
                        }
                    }
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -4
                        radius: width / 2
                        color: "transparent"
                        border.color: page.prefs.accent
                        border.width: 3
                        visible: swatch.Accessible.checked
                    }
                    Ink {
                        visible: swatch.Accessible.checked
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 28
                        text: swatch.Accessible.name
                        anchors.horizontalCenterOffset: swatch.index === 9 ? -18 : 0
                        color: page.prefs.muted
                        font.pixelSize: 11
                    }
                }
            }
        }
        Rule { y: 59 }
        Setting { y: 60; prefs: page.prefs; title: qsTr("Text highlight color"); key: "highlight"; choices: prefs.names; swatch: true; last: true }
    }
    Rectangle {
        width: parent.width
        height: page.prefs.live ? 78 : 124
        color: page.prefs.group
        radius: 12
        Caption { text: qsTr("Icon style") }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 20
            y: 14
            spacing: 24
            Repeater {
                model: [qsTr("Default"), qsTr("Dark"), qsTr("Clear"), qsTr("Tinted")]
                Sample {
                    objectName: "style" + index
                    width: 29
                    sampleHeight: 29
                    selected: page.prefs.iconStyle === index
                    onClicked: page.prefs.iconStyle = index
                    Tile { width: 29; height: 29; prefs: page.prefs; kind: 7; styleIndex: parent.index }
                }
            }
        }
        Rule { y: 85; visible: !page.prefs.live }
        Setting { visible: !page.prefs.live; y: 86; prefs: page.prefs; title: qsTr("Folder color"); key: "folder"; choices: prefs.names; swatch: true; last: true }
    }
    Rectangle {
        width: parent.width
        height: 38
        color: page.prefs.group
        radius: 12
        Setting {
            prefs: page.prefs
            title: qsTr("Show scroll bars")
            key: "scrollBars"
            choices: [qsTr("Automatically"), qsTr("While scrolling"), qsTr("Always")]
            last: true
        }
    }
    Rectangle {
        width: parent.width; height: 194; radius: 15; clip: true
        visible: page.prefs.live
        color: page.prefs.group
        Image {
            anchors.fill: parent; fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(900,510); asynchronous: true
            source: page.prefs.preview.toString().match(/\.(png|jpe?g|bmp|webp|gif)$/i) ? page.prefs.preview : ""
        }
        Rectangle {
            width: parent.width; height: 25; color: Qt.alpha(page.prefs.panel,.72)
            Ink { x: 10; height: 25; text: qsTr("Appearance Preview"); font.weight: Font.DemiBold; color: page.prefs.ink }
            StatusGlyph { anchors.right: parent.right; anchors.rightMargin: 10; width: 28; height: 24; symbol: "controls"; ink: page.prefs.ink }
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 52; width: 158; height: 48; radius: 14; color: Qt.alpha(page.prefs.panel,.92)
            Rectangle {
                anchors.centerIn: parent; width: 118; height: 26; radius: 8; color: page.prefs.accent
                Ink { anchors.centerIn: parent; text: page.prefs.names[page.prefs.accentIndex]; color: page.prefs.accentText }
            }
        }
        DockGlass {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 126; width: 234; height: 56; dark: page.prefs.dark; tint: page.prefs.glass
            Row {
                anchors.centerIn: parent; spacing: 6
                Repeater {
                    model: ["folio","omawrite","omacalc","zen-browser","foot"]
                    AppTile {
                        required property string modelData
                        width: 38; options: page.prefs; name: modelData; icon: Qt.resolvedUrl("../icons/"+modelData+".svg").toString()
                    }
                }
            }
        }
    }
}
