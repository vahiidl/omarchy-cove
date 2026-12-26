pragma ComponentBehavior: Bound
import QtQuick

Column {
    id: page
    objectName: "pointer"
    required property Preferences prefs
    required property bool pad
    property int tab: 0
    property real offset: 0
    property bool secondaryHit: false
    readonly property bool natural: pad ? prefs.padNatural : prefs.natural
    readonly property real scroll: pad ? prefs.padScroll : prefs.scroll
    readonly property int secondary: pad ? prefs.padSecondary : prefs.secondary
    spacing: 16
    Row {
        x: 4
        spacing: 10
        Rectangle {
            width: (page.width - 18) / 2
            height: 138
            color: page.prefs.group
            radius: 11
            Rectangle {
                anchors.centerIn: parent
                width: page.pad ? 94 : 44
                height: page.pad ? 70 : 86
                radius: page.pad ? 8 : 21
                color: page.prefs.panel
                border.width: 2
                border.color: page.prefs.track
                Rectangle {
                    width: 11
                    height: 11
                    radius: 6
                    x: parent.width / 2 - 5 + (area.containsMouse ? (area.mouseX / area.width - 0.5) * (parent.width - 16) : 0)
                    y: area.containsMouse ? 7 + area.mouseY / area.height * (parent.height - 25) : 15
                    color: page.prefs.accent
                    opacity: area.pressed ? 1 : 0.68
                }
            }
        }
        Rectangle {
            id: screen
            width: (page.width - 18) / 2
            height: 138
            radius: 4
            gradient: Gradient {
                GradientStop { position: 0; color: "#2885cb" }
                GradientStop { position: 1; color: "#74c4fb" }
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 13
                width: parent.width * 0.73
                height: 102
                color: "#a3d4f5"
                radius: 3
                clip: true
                Column {
                    y: -50 + page.offset
                    x: 10
                    spacing: 5
                    Repeater {
                        model: 6
                        Row {
                            id: strip
                            required property int index
                            spacing: 5
                            Rectangle {
                                width: 28
                                height: 28
                                radius: 3
                                color: "white"
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 18
                                    height: 18
                                    radius: strip.index % 2 ? 9 : 3
                                    color: ["#7f72ea", "#fc7051", "#49c7ea"][strip.index % 3]
                                }
                            }
                            Column {
                                y: 3
                                spacing: 3
                                Repeater {
                                    model: 4
                                    Rectangle {
                                        required property int index
                                        height: 3
                                        width: screen.width * 0.4 - index * 6
                                        color: "#65ace1"
                                    }
                                }
                            }
                        }
                    }
                }
                Rectangle { width: parent.width; height: 10; color: "#deeffb" }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 123
                spacing: 2
                Repeater {
                    model: page.prefs.colors
                    Rectangle { required property string modelData; width: 10; height: 10; radius: 2; color: modelData }
                }
            }
            Ink {
                x: Math.max(0, Math.min(screen.width - width, screen.width/2 + (area.mouseX - screen.width/2) * (0.25 + 1.5 * page.prefs.tracking)))
                y: Math.max(0, Math.min(screen.height - height, screen.height/2 + (area.mouseY - screen.height/2) * (0.25 + 1.5 * page.prefs.tracking)))
                visible: area.containsMouse
                color: "#131417"
                text: "➤"
                rotation: -130
            }
            Rectangle {
                anchors.centerIn: parent
                width: feedback.implicitWidth + 18
                height: 27
                radius: 6
                visible: message.running
                color: page.prefs.panel
                Ink { id: feedback; anchors.centerIn: parent; text: page.secondaryHit ? qsTr("Secondary click") : qsTr("Click") }
                Timer { id: message; interval: 800 }
            }
            MouseArea {
                id: area
                objectName: "demo"
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                anchors.fill: parent
                cursorShape: Qt.BlankCursor
                onClicked: mouse => {
                    if (page.pad && !page.prefs.tap && mouse.button === Qt.LeftButton) return
                    page.secondaryHit = !page.pad && page.prefs.live ?
                        mouse.button === (page.secondary ? Qt.LeftButton : Qt.RightButton) :
                        page.secondary === 1 && mouse.button === Qt.RightButton ||
                        page.secondary === 2 && mouse.button === Qt.LeftButton
                    message.restart()
                }
                onWheel: wheel => {
                    const amount = (wheel.pixelDelta.y || wheel.angleDelta.y / 8) * (page.scroll * 2 + 0.1)
                    page.offset = Math.max(-40, Math.min(42, page.offset + amount * (page.natural ? -1 : 1)))
                }
            }
        }
    }
    Rectangle {
        width: parent.width
        height: 24
        radius: 6
        color: page.prefs.sidebar
        Row {
            anchors.fill: parent
            Repeater {
                model: [qsTr("Point & Click"), qsTr("Scrolling")]
                CoveButton {
                    required property int index
                    required property string modelData
                    objectName: "tab" + index
                    width: page.width / 2
                    height: 24
                    text: modelData
                    fill: page.tab === index ? page.prefs.accent : "transparent"
                    ink: page.tab === index ? page.prefs.accentText : page.prefs.ink
                    onClicked: page.tab = index
                }
            }
        }
    }
    Rectangle {
        width: parent.width
        height: options.height
        color: page.prefs.group
        radius: 12
        Column {
            id: options
            width: parent.width
            Item {
                width: parent.width
                height: 50
                Ink { x: 10; y: 10; text: page.tab ? qsTr("Scrolling speed") : qsTr("Tracking speed") }
                Adjust {
                    id: speed
                    objectName: page.tab ? "scroll" : "tracking"
                    prefs: page.prefs
                    Accessible.name: page.tab ? qsTr("Scrolling speed") : qsTr("Tracking speed")
                    width: parent.width * 0.53
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    y: 5
                    value: page.tab ? page.scroll : prefs.tracking
                    ticks: 10
                    onMoved: {
                        if (!page.tab) prefs.tracking = value
                        else if (page.pad) prefs.padScroll = value
                        else prefs.scroll = value
                    }
                }
                Ink { x: speed.x; y: 28; text: qsTr("Slow"); font.pixelSize: 10 }
                Ink { anchors.right: speed.right; y: 28; text: qsTr("Fast"); font.pixelSize: 10 }
                Rectangle { x: 10; width: parent.width - 20; height: 1; y: 49; color: page.prefs.line }
            }
            Setting {
                prefs: page.prefs
                visible: page.pad ? page.tab === 1 : true
                key: page.pad ? "padNatural" : "natural"
                title: qsTr("Natural scrolling")
                detail: qsTr("Content tracks finger movement")
                last: page.tab === 1
            }
            Setting {
                prefs: page.prefs
                visible: !page.tab
                title: qsTr("Secondary click")
                key: page.pad ? "padSecondary" : "secondary"
                choices: page.prefs.live ? (page.pad ? [qsTr("Button areas"), qsTr("Two fingers")] :
                    [qsTr("Right button"),qsTr("Left button")]) :
                    page.pad ? [qsTr("Off"), qsTr("Click with Two Fingers")] :
                    [qsTr("Off"), qsTr("Click Right Side"), qsTr("Click Left Side")]
                last: !page.pad
            }
            Setting {
                prefs: page.prefs
                visible: page.pad && !page.tab
                title: qsTr("Tap to click")
                detail: qsTr("Tap with one finger")
                key: "tap"
                last: true
            }
        }
    }
    Ink {
        x: 10
        width: parent.width - 20
        text: qsTr("Move, click or scroll in the blue sample. Tracking speed is shared.")
        font.pixelSize: 11
        wrapMode: Text.WordWrap
        color: page.prefs.muted
    }
}
