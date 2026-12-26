pragma ComponentBehavior: Bound
import QtQuick

Column {
    id: page
    required property Preferences prefs
    spacing: 10
    Ink { x: 10; text: qsTr("Window layout"); font.weight: Font.DemiBold }
    Rectangle {
        width: parent.width
        height: 89
        color: page.prefs.group
        radius: 12
        Column {
            width: parent.width
            Setting {
                prefs: page.prefs
                key: "windowLayout"
                title: qsTr("Current workspace")
                choices: [qsTr("Tiling"), qsTr("Floating"), qsTr("Scrolling")]
            }
            Setting {
                prefs: page.prefs
                key: "defaultLayout"
                title: qsTr("Default layout")
                detail: qsTr("For new and empty workspaces")
                choices: [qsTr("Tiling"), qsTr("Floating"), qsTr("Scrolling")]
                last: true
            }
        }
    }
    Ink { x: 10; text: qsTr("Window appearance"); font.weight: Font.DemiBold }
    Rectangle {
        width: parent.width
        height: 224
        color: page.prefs.group
        radius: 12
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 0.66
            height: 144
            radius: page.prefs.rounding
            color: page.prefs.panel
            border.width: page.prefs.border
            border.color: page.prefs.accent
            Repeater {
                model: page.prefs.shadows ? 8 : 0
                Rectangle {
                    required property int index
                    z: -1
                    x: -index
                    y: 3 - index
                    width: parent.width + index * 2
                    height: parent.height + index * 2
                    radius: page.prefs.rounding + index
                    color: "#07000000"
                }
            }
            Row {
                x: 16
                y: 15
                spacing: 6
                Repeater {
                    model: ["#ff6059","#ffbd2e","#29c841"]
                    Rectangle { required property string modelData; width: 12; height: 12; radius: 6; color: modelData }
                }
            }
            Ink { anchors.centerIn: parent; text: qsTr("Window"); color: page.prefs.muted }
        }
    }
    Rectangle {
        width: parent.width
        height: 189
        radius: 12
        color: page.prefs.group
        Column {
            width: parent.width
            Setting {
                prefs: page.prefs
                key: "highlightWindow"
                title: qsTr("Highlight focused window")
                detail: qsTr("Follows the pointer when pointer focus is enabled")
            }
            Repeater {
                model: ["rounding","border"]
                Item {
                    id: row
                    required property int index
                    required property string modelData
                    width: page.width
                    height: 50
                    Ink {
                        id: title
                        x: 10
                        height: parent.height
                        text: row.index ? qsTr("Border width") : qsTr("Corner radius")
                    }
                    Adjust {
                        x: parent.width * 0.42
                        width: parent.width * 0.44
                        anchors.verticalCenter: parent.verticalCenter
                        objectName: row.modelData
                        Accessible.name: title.text
                        prefs: page.prefs
                        stepSize: 1
                        enabled: !row.index || page.prefs.highlightWindow
                        from: row.index ? 1 : 0
                        to: row.index ? 6 : 30
                        value: prefs[row.modelData]
                        onMoved: prefs[row.modelData] = Math.round(value)
                    }
                    Ink { x: parent.width * 0.89; height: parent.height; text: qsTr("%1 px").arg(page.prefs[row.modelData]) }
                }
            }
            Setting { title: qsTr("Window shadows"); key: "shadows"; prefs: page.prefs; last: true }
        }
    }
}
