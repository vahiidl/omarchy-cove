pragma ComponentBehavior: Bound
import QtQuick

// Generated art already includes the plate and 8px safe area on a 256px canvas.
// Give newly installed apps the same silhouette until the theme is regenerated.
Item {
    id: tile
    required property string icon
    required property string name
    property var options: ({})
    readonly property int style: options.iconStyle || 0
    readonly property color tint: ["#0674ed","#007aff","#9d40ad","#ef4796","#eb343d","#ff8512","#ffc529","#57b942","#929296","#96a6d7"][options.accentIndex || 0]
    readonly property bool prepared: icon.includes("/icons/cove-mac/") || icon.includes("/vahid.cove/icons/") || icon.endsWith("/assets/grid.svg")
    height: width
    Rectangle {
        anchors.centerIn: parent
        width: Math.round(tile.width*240/256)
        height: width
        radius: width*56/240
        visible: tile.style!==0 || !tile.prepared || image.status !== Image.Ready
        border.color: tile.style ? "#65ffffff" : "transparent"
        color: tile.style===1 ? "#18191f" : tile.style===2 ? "#489da6b6" : tile.style===3 ? Qt.darker(tile.tint,1.3) : image.status === Image.Ready ? "#eef1f6" : "#4477d8"
        Ink {
            anchors.centerIn: parent
            visible: image.status !== Image.Ready
            text: tile.name.slice(0,1).toUpperCase()
            font.pixelSize: parent.width*0.49
            color: "white"
        }
    }
    Image {
        id: image
        anchors.centerIn: parent
        width: tile.prepared && !tile.style ? tile.width : Math.round(tile.width*0.67)
        height: width
        source: tile.icon
        sourceSize: tile.width<=64 ? Qt.size(96,96) : Qt.size(192,192)
        fillMode: Image.PreserveAspectFit
        mipmap: true
        opacity: tile.style===2 ? .77 : 1
    }
    Rectangle {
        visible: tile.style>0 || !tile.prepared
        anchors.centerIn: parent; width: parent.width*.935; height: width; radius: width*.23
        border.color: "#42ffffff"
        gradient: Gradient {
            GradientStop { position: 0; color: tile.style===3 ? Qt.alpha(tile.tint,.46) : "#33ffffff" }
            GradientStop { position: 1; color: tile.style===3 ? Qt.alpha(tile.tint,.34) : "#12000000" }
        }
    }
}
