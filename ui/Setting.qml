pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic

Item {
    id: row
    required property Preferences prefs
    required property string title
    required property string key
    property string symbol: ""
    property color tileColor: "#1685f8"
    property string detail: ""
    property bool studioFlag: false
    property var choices: []
    property bool last: false
    property bool swatch: false
    readonly property bool menu: choices.length > 0
    width: parent.width
    height: detail ? 51 : 38

    Loader {
        x: 10; anchors.verticalCenter: parent.verticalCenter
        active: !!row.symbol
        sourceComponent: Rectangle {
            width: 22; height: 22; radius: 6
            color: row.tileColor
            StatusGlyph {
                anchors.centerIn: parent
                width: 20; height: 15
                ink: "white"; symbol: row.symbol
            }
        }
    }
    Column {
        x: row.symbol ? 41 : 10
        anchors.verticalCenter: parent.verticalCenter
        width: control.x - x - 4
        Ink { width: parent.width; text: row.title; maximumLineCount: 2; wrapMode: Text.Wrap }
        Ink { width: parent.width; visible: !!row.detail; text: row.detail; color: row.prefs.muted; font.pixelSize: 11 }
    }
    Rectangle {
        visible: !row.last
        x: 10
        width: parent.width - 20
        height: 1
        anchors.bottom: parent.bottom
        color: row.prefs.line
    }
    Loader {
        id: control
        anchors.right: parent.right
        anchors.rightMargin: row.menu ? 9 : 7
        anchors.verticalCenter: parent.verticalCenter
        sourceComponent: row.menu ? menuControl : switchControl
    }
    Component {
        id: switchControl
        Switch {
            id: toggle
            objectName: row.key
            Accessible.name: row.title
            Accessible.description: row.detail
            width: 42
            height: 30
            checked: !row.menu && (row.studioFlag ? !!row.prefs.studio[row.key] : row.prefs[row.key])
            onToggled: {
                if (row.studioFlag) row.prefs.customize(row.key,checked)
                else row.prefs[row.key]=checked
            }
            indicator: Rectangle {
                anchors.centerIn: parent
                width: 36
                height: 16
                radius: 8
                color: toggle.checked ? row.prefs.accent : row.prefs.track
                border.width: toggle.visualFocus ? 2 : 0
                border.color: row.prefs.ink
                Rectangle {
                    x: toggle.checked ? 15 : 2
                    y: 1
                    width: 19
                    height: 14
                    radius: 7
                    color: "white"
                    border.color: "#14000000"
                    Behavior on x { NumberAnimation { duration: row.prefs.motion; easing.type: Easing.OutCubic } }
                }
            }
        }
    }
    Component {
        id: menuControl
        ComboBox {
            id: picker
            objectName: row.key
            Accessible.name: row.title
            Accessible.description: row.detail
            model: row.choices
            currentIndex: row.menu ? row.prefs[row.key] : -1
            onActivated: index => row.prefs[row.key]=index
            width: Math.min(row.width * 0.56, Math.max(122, implicitContentWidth + 34))
            height: 28
            rightPadding: 26
            leftPadding: 2
            background: Rectangle {
                radius: 6
                color: picker.hovered ? row.prefs.line : "transparent"
                border.width: picker.visualFocus ? 2 : 0
                border.color: row.prefs.accent
            }
            contentItem: Ink {
                text: picker.displayText
                horizontalAlignment: Text.AlignRight
                Rectangle {
                    visible: row.swatch
                    anchors.right: parent.right
                    anchors.rightMargin: parent.paintedWidth + 7
                    anchors.verticalCenter: parent.verticalCenter
                    width: 15
                    height: 15
                    radius: 8
                    color: row.prefs.colors[picker.currentIndex] || row.prefs.accent
                }
            }
            indicator: Chevron { ink: row.prefs.muted }
            delegate: ItemDelegate {
                id: choice
                required property string modelData
                required property int index
                width: picker.width
                highlighted: picker.highlightedIndex === index
                contentItem: Ink { text: choice.modelData }
            }
        }
    }
}
