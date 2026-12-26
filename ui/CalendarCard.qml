pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic

Item {
    id: card
    required property color ink
    implicitWidth: 350
    implicitHeight: 273
    property date today: new Date()
    property date month: today
    function step(delta) { month = new Date(month.getFullYear(),month.getMonth()+delta,1,12) }
    Timer { interval: 60000; running: card.visible; repeat: true; onTriggered: card.today = new Date() }
    Ink {
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.right: nav.left
        font.pixelSize: 17
        font.weight: Font.DemiBold
        height: 30
        text: card.month.toLocaleDateString(Qt.locale(),"MMMM yyyy")
        color: card.ink
    }
    Row {
        id: nav
        anchors.right: parent.right
        spacing: 3
        CoveButton { text: "‹"; Accessible.name: qsTr("Previous month"); ink: card.ink; onClicked: card.step(-1) }
        CoveButton { text: qsTr("Today"); fill: Qt.alpha(card.ink,0.09); ink: card.ink; onClicked: card.month = card.today }
        CoveButton { text: "›"; Accessible.name: qsTr("Next month"); ink: card.ink; onClicked: card.step(1) }
    }
    DayOfWeekRow {
        y: 36; width: parent.width; height: 26
        locale: days.locale
        delegate: Ink {
            required property var model
            text: model.shortName
            horizontalAlignment: Text.AlignHCenter
            color: Qt.alpha(card.ink,0.65)
            font.weight: Font.Medium
        }
    }
    MonthGrid {
        id: days
        y: 63; width: parent.width; height: parent.height-y
        year: card.month.getFullYear()
        month: card.month.getMonth()
        delegate: Item {
            id: cell
            required property var model
            readonly property bool current: model.day===card.today.getDate() &&
                model.month===card.today.getMonth() && model.year===card.today.getFullYear()
            Rectangle {
                anchors.centerIn: parent
                width: 29; height: 29; radius: 15
                visible: cell.current; color: "#e43743"
            }
            Ink {
                anchors.centerIn: parent
                text: cell.model.day
                font.pixelSize: 14
                font.weight: cell.current ? Font.Bold : Font.Normal
                color: cell.current ? "white" : card.ink
                opacity: cell.model.month===days.month || cell.current ? 1 : 0.35
            }
        }
    }
}
