import QtQuick
import QtQuick.Controls.Basic

AbstractButton {
    id: button
    property color fill: "transparent"
    property color ink: palette.windowText
    property int radius: 6
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: text
    opacity: enabled ? (down ? 0.72 : 1) : 0.34
    implicitWidth: Math.max(24, implicitContentWidth + 16)
    implicitHeight: 25
    contentItem: Ink {
        text: button.text
        color: button.ink
        horizontalAlignment: Text.AlignHCenter
    }
    background: Rectangle {
        radius: button.radius
        color: button.fill
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: button.hovered ? "#16888888" : "transparent"
        }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: button.radius + 2
        visible: button.visualFocus
        color: "transparent"
        border.width: 2
        border.color: button.palette.windowText
        z: 2
    }
    Keys.onEnterPressed: click()
    Keys.onReturnPressed: click()
}
