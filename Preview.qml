import QtQuick
import "ui"

Window {
    title: qsTr("Cove — Desktop Preview")
    width: 1180
    height: 820
    minimumWidth: 420
    minimumHeight: 420
    visible: true
    Desktop {
        anchors.fill: parent
        motion: Qt.application.arguments.includes("--motion") ? 180 : 0
        onExitRequested: Qt.quit()
    }
}
