pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic

FocusScope {
    id: view
    required property Preferences prefs
    required property Item windowItem
    required property bool windowOpen
    readonly property Spaces spaces: prefs.spaces
    readonly property bool showWindow: windowOpen && spaces.windowSpace === spaces.current
    readonly property int cardWidth: Math.min(154, Math.round(width * 0.30))
    readonly property int cardHeight: Math.round(cardWidth * 0.61)
    readonly property int stride: cardWidth + 26
    readonly property alias windowContainer: container
    property int dropIndex: -1
    focus: true

    function choose(index) {
        spaces.select(index)
        spaces.overview = false
    }
    function reveal(index) {
        const left = index * stride
        const right = left + stride
        if (left < strip.contentX) strip.contentX = left
        if (right > strip.contentX + strip.width) strip.contentX = right - strip.width
        strip.returnToBounds()
    }
    Component.onCompleted: {
        view.forceActiveFocus()
        reveal(spaces.current)
    }
    Connections {
        target: view.spaces
        function onCurrentChanged() { view.reveal(view.spaces.current) }
    }
    Image { anchors.fill: parent; source: view.prefs.image; fillMode: Image.PreserveAspectCrop }
    Rectangle { anchors.fill: parent; color: "#5509152a" }
    MouseArea { anchors.fill: parent; onClicked: view.spaces.overview = false }
    Rectangle {
        id: shelf
        width: parent.width
        height: view.cardHeight + 60
        color: "#8a10121a"
        MouseArea { anchors.fill: parent }
        Flickable {
            id: strip
            objectName: "strip"
            width: Math.min(parent.width - 92, contentWidth)
            x: Math.min((parent.width - width)/2, parent.width - width - 72)
            height: parent.height
            contentWidth: view.spaces.count * view.stride
            contentHeight: height
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            ScrollBar.horizontal: ScrollBar {}
            Row {
                Repeater {
                    model: view.spaces.count
                    Item {
                        id: cell
                        required property int index
                        width: view.stride
                        height: shelf.height
                        HoverHandler { id: hover }
                        CoveButton {
                            id: card
                            objectName: "space" + cell.index
                            x: 13
                            y: 20
                            width: view.cardWidth
                            height: view.cardHeight
                            Accessible.name: qsTr("Desktop %1").arg(cell.index + 1)
                            Accessible.checked: cell.index === view.spaces.current
                            onClicked: view.choose(cell.index)
                            Photo {
                                anchors.fill: parent
                                source: "../assets/" + view.prefs.pictures[view.spaces.backgrounds[cell.index] ?? 0] + ".png"
                                radius: 8
                            }
                            Rectangle {
                                visible: view.windowOpen && cell.index === view.spaces.windowSpace
                                anchors.centerIn: parent
                                width: parent.width * 0.48
                                height: width * 0.92
                                radius: 3
                                color: view.prefs.panel
                                Rectangle {
                                    width: parent.width * 0.31
                                    height: parent.height
                                    color: view.prefs.sidebar
                                    radius: 3
                                    Rectangle {
                                        y: 12
                                        width: parent.width
                                        height: 4
                                        color: view.prefs.accent
                                    }
                                }
                                Rectangle {
                                    x: parent.width * 0.36
                                    y: 7
                                    width: parent.width * 0.57
                                    height: parent.height - 14
                                    color: view.prefs.group
                                }
                            }
                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: -4
                                radius: 11
                                color: "transparent"
                                border.width: 3
                                border.color: view.dropIndex === cell.index ? "white" :
                                    cell.index === view.spaces.current ? view.prefs.accent : "transparent"
                            }
                            Ink {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: parent.height + 8
                                text: card.Accessible.name
                                color: "white"
                                font.weight: Font.Medium
                            }
                        }
                        CoveButton {
                            objectName: "remove" + cell.index
                            visible: view.spaces.count > 1
                            opacity: hover.hovered || visualFocus ? 1 : 0
                            x: 3
                            y: 10
                            width: 21
                            height: 21
                            radius: 11
                            fill: "white"
                            text: "×"
                            ink: "#17171a"
                            Accessible.name: qsTr("Remove Desktop %1").arg(cell.index + 1)
                            onClicked: view.spaces.remove(cell.index)
                        }
                    }
                }
            }
        }
        CoveButton {
            objectName: "add"
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            enabled: view.spaces.count < view.spaces.limit
            width: 48
            height: 48
            radius: 24
            Accessible.name: qsTr("Add desktop")
            contentItem: Ink { text: "+"; color: "white"; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 36 }
            onClicked: {
                view.spaces.add()
                view.reveal(view.spaces.count - 1)
            }
        }
    }
    Ink {
        anchors.centerIn: parent
        color: "white"
        visible: !view.showWindow
        text: qsTr("No Available Windows")
        font.pixelSize: 18
        font.weight: Font.DemiBold
    }
    Item {
        id: miniature
        Component.onCompleted: if (view.prefs.motion) enter.start()
        NumberAnimation {
            id: enter
            target: miniature
            property: "opacity"
            from: 0
            to: 1
            duration: view.prefs.motion
            easing.type: Easing.OutCubic
        }
        visible: view.showWindow
        width: Math.min(view.width*0.68, (view.height-shelf.height-64) * view.windowItem.width/view.windowItem.height, 580)
        height: width * view.windowItem.height / view.windowItem.width
        x: (view.width - width)/2 + handle.dx
        y: shelf.height + (view.height - shelf.height - height)/2 - 12 + handle.dy
        scale: handle.dragging ? 0.95 : 1
        Behavior on scale { NumberAnimation { duration: view.prefs.motion; easing.type: Easing.OutCubic } }
        Item { id: container; anchors.fill: parent }
        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            color: "transparent"
            radius: 18
            border.width: 3
            border.color: handle.containsMouse ? view.prefs.accent : "transparent"
        }
        Ink {
            y: parent.height + 7
            anchors.horizontalCenter: parent.horizontalCenter
            text: qsTr("System Settings")
            color: "white"
            font.weight: Font.Medium
        }
        MouseArea {
            id: handle
            objectName: "overviewWindow"
            anchors.fill: parent
            hoverEnabled: true
            property point start
            property real dx: 0
            property real dy: 0
            readonly property bool dragging: Math.abs(dx) + Math.abs(dy) > 5
            onPressed: mouse => start = mapToItem(view, mouse.x, mouse.y)
            onPositionChanged: mouse => {
                if (!pressed) return
                const point = mapToItem(view, mouse.x, mouse.y)
                dx = point.x - start.x
                dy = point.y - start.y
                const pos = point.x - strip.x
                view.dropIndex = pos >= 0 && pos < strip.width && point.y >= 0 && point.y <= shelf.height ?
                    Math.floor((pos + strip.contentX) / view.stride) : -1
            }
            function reset() {
                dx = dy = 0
                view.dropIndex = -1
            }
            onCanceled: reset()
            onReleased: {
                const moved = dragging
                if (moved && view.dropIndex >= 0 && view.dropIndex < view.spaces.count)
                    view.spaces.windowSpace = view.dropIndex
                reset()
                if (!moved) view.spaces.overview = false
            }
        }
    }
}
