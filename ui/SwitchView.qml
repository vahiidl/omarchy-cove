pragma ComponentBehavior: Bound
import QtQuick

Rectangle {
    id: view
    property int motion: 0
    property var options: ({})
    required property var apps
    required property int current
    required property int available
    readonly property int tile: Math.max(50, Math.min(108, Math.floor((available-36) / Math.max(1, apps.length))))
    readonly property int count: Math.max(1, Math.floor((available-36)/tile))
    readonly property int start: Math.max(0, Math.min(apps.length-count, current-Math.floor(count/2)))
    implicitWidth: Math.min(count,apps.length)*tile + 28
    implicitHeight: tile + 52
    radius: Math.round(tile*0.3)
    color: "#c526262b"
    border.color: "#3dffffff"
    clip: true
    Rectangle {
        x: 14+view.tile*(view.current-view.start); y: 12
        width: view.tile; height: width; radius: width*.215
        visible: view.apps.length>0; color: "#51ffffff"
        Behavior on x { NumberAnimation { duration: view.motion; easing.type: Easing.OutCubic } }
    }
    Row {
        x: 14
        y: 12
        Repeater {
            model: view.apps.slice(view.start, view.start+view.count)
            Rectangle {
                id: card
                required property int index
                required property var modelData
                width: view.tile
                height: width
                radius: Math.round(width*0.215)
                color: "transparent"
                AppTile {
                    anchors.centerIn: parent
                    width: Math.round(parent.width*0.84)
                    options: view.options
                    icon: card.modelData.icon || ""
                    name: card.modelData.name
                }
            }
        }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: view.tile+16
        width: parent.width-20
        color: "white"
        font.family: "Adwaita Sans"
        font.weight: Font.Medium
        font.pixelSize: 14
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: view.apps[view.current]?.name || ""
    }
}
