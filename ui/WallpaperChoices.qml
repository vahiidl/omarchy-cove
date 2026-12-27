pragma ComponentBehavior: Bound
import QtQuick

Column {
    id: gallery
    required property Preferences prefs
    property string externalTitle: ""
    property string externalGroup: ""
    property url externalPreview: ""
    property bool pending: false
    readonly property bool external: typeof prefs.wallpaper === "string"
    function preview(index) { return Qt.resolvedUrl("../assets/previews/"+prefs.pictures[index]+".jpg") }
    spacing: 15

    Row {
        width: parent.width
        spacing: 12
        Item {
            width: Math.round(gallery.width*0.34); height: Math.round(width*0.625)
            Photo { anchors.fill: parent; radius: 8; visible: !gallery.external; source: gallery.preview(gallery.external ? 0 : gallery.prefs.wallpaper) }
            Image {
                anchors.fill: parent
                visible: gallery.external
                asynchronous: true; cache: false
                sourceSize: Qt.size(420,265)
                source: visible ? gallery.externalPreview : ""
                fillMode: Image.PreserveAspectCrop
                clip: true
            }
        }
        Rectangle {
            width: gallery.width - Math.round(gallery.width*0.34) - 12
            height: 78; radius: 12; color: gallery.prefs.group
            Ink {
                x: 11; width: parent.width-22; height: 39; font.weight: Font.DemiBold
                text: gallery.external ? gallery.externalTitle : gallery.prefs.titles[gallery.prefs.wallpaper]
            }
            Rectangle { x: 11; width: parent.width-22; y: 39; height: 1; color: gallery.prefs.line }
            Ink {
                x: 11; width: parent.width-22; y: 39; height: 39
                color: gallery.pending ? gallery.prefs.accent : gallery.prefs.muted
                text: gallery.pending ? qsTr("Preview · Apply to set") : gallery.external ? gallery.externalGroup :
                    gallery.prefs.wallpaper === 5 ? (gallery.prefs.dark ? qsTr("Arc Dark · Intro") : qsTr("Arc Light · Intro")) :
                    gallery.prefs.wallpaper >= 3 ? qsTr("Includes an intro") : qsTr("Cove wallpapers")
            }
        }
    }
    Rectangle { width: gallery.width; height: 1; color: gallery.prefs.line }
    Repeater {
        model: [[5,3,4],[0,1,2]]
        Column {
            id: group
            required property var modelData
            required property int index
            spacing: 10
            Ink { text: group.index === 0 ? qsTr("Arc") : qsTr("Cove Originals"); font.weight: Font.DemiBold }
            Row {
                x: 4
                spacing: 12
                Repeater {
                    model: group.modelData
                    CoveButton {
                        id: tile
                        required property int modelData
                        objectName: "wall" + modelData
                        Accessible.name: modelData === 5 ? qsTr("Follow Appearance") : gallery.prefs.titles[modelData]
                        width: (gallery.width-32)/3
                        height: Math.round(width*0.64)+24
                        onClicked: {
                            if (gallery.prefs.live) gallery.prefs.wallpaper = modelData
                            else gallery.prefs.spaces.setWallpaper(modelData)
                        }
                        contentItem: Item {
                            Photo {
                                id: photo
                                width: parent.width; height: parent.height-24; radius: 7
                                source: gallery.preview(tile.modelData===5 ? 3 : tile.modelData)
                            }
                            Loader {
                                active: tile.modelData === 5
                                anchors.right: photo.right
                                width: photo.width/2; height: photo.height
                                clip: true
                                sourceComponent: Item {
                                    Photo {
                                        anchors.right: parent.right
                                        width: photo.width; height: photo.height; radius: 7
                                        source: gallery.preview(4)
                                    }
                                }
                            }
                            Rectangle {
                                anchors.fill: photo; anchors.margins: -3
                                visible: tile.modelData === gallery.prefs.wallpaper
                                color: "transparent"; radius: 10; border.width: 2.5
                                border.color: gallery.prefs.accent
                            }
                            Ink {
                                anchors.bottom: parent.bottom
                                width: parent.width; height: 21; font.pixelSize: 11
                                text: tile.Accessible.name
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }
                    }
                }
            }
        }
    }
}
