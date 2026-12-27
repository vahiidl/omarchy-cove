pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import "NoticeModel.js" as Notices
import "NoticeTargets.js" as Targets

Item {
    id: center
    required property string live
    required property string history
    required property var hidden
    required property bool quiet
    required property color ink
    required property var resolveIcon
    signal dismiss(var ids)
    signal restore(var ids)
    property int motion: 0
    property var recentlyCleared: []
    function clearRows(ids) {
        recentlyCleared=ids.slice(0,250)
        dismiss(ids)
        undoTimeout.restart()
    }
    function undoClear() {
        undoTimeout.stop()
        restore(recentlyCleared)
        recentlyCleared=[]
    }
    Timer { id: undoTimeout; interval: 6000; onTriggered: center.recentlyCleared=[] }
    signal focusToggle()
    signal manage()
    signal openLatest()
    signal openCard(var target)
    property string unavailableId: ""
    function activate(row) {
        if (protectedView) return
        const selected=Notices.selected(row.id,live,history,hidden,Date.now()/1000,policies)
        if (!selected) return
        unavailableId=""
        openCard(Object.assign({id:row.id},Targets.destination(selected)))
    }
    signal diagnose(string pid)
    property var policies: ({})
    property bool protectedView: false
    property bool showBody: false
    property var expanded: []
    property double now: Date.now()/1000
    readonly property color muted: Qt.alpha(ink,0.68)
    readonly property bool actionable: !protectedView && Notices.actionable(live,hidden,now,policies)
    readonly property var groups: protectedView ? [] : Notices.collect(live, history, hidden, now, policies)
    readonly property real preferred: Math.min(646,Math.max(205,stack.implicitHeight+86))
    function age(ts) {
        const mins = Math.floor((now-ts)/60)
        return mins < 1 ? qsTr("now") : mins < 60 ? qsTr("%1m ago").arg(mins) : qsTr("%1h ago").arg(Math.floor(mins/60))
    }
    function flip(name) {
        expanded = expanded.includes(name) ? expanded.filter(n => n !== name) : expanded.concat([name])
    }
    Timer { interval: 60000; repeat: true; running: center.visible; onTriggered: center.now = Date.now()/1000 }
    Ink {
        x: 5; y: 1
        text: qsTr("Notifications")
        font.pixelSize: 21
        font.weight: Font.DemiBold
        color: center.ink
    }
    Row {
        anchors.right: parent.right; y: 37; spacing: 5
        visible: center.actionable
        CoveButton { text: qsTr("Open Latest"); ink: center.ink; fill: Qt.alpha(ink,.1); onClicked: if (center.actionable) center.openLatest() }
        CoveButton { text: qsTr("Actions…"); ink: center.ink; fill: Qt.alpha(ink,.1); onClicked: if (center.actionable) center.manage() }
    }
    CoveButton {
        anchors.right: parent.right
        text: center.recentlyCleared.length ? qsTr("Undo") : qsTr("Clear All")
        visible: center.groups.length > 0 || center.recentlyCleared.length>0
        ink: center.ink
        radius: 13
        fill: Qt.alpha(ink,0.1)
        onClicked: {
            if (center.recentlyCleared.length) { center.undoClear(); return }
            const ids = []
            for (const group of center.groups) for (const row of group.rows) ids.push(row.id)
            center.clearRows(ids)
        }
    }
    CoveButton {
        x: 3; y: 37
        radius: 13
        text: center.quiet ? qsTr("☾  Do Not Disturb On") : qsTr("☾  Do Not Disturb")
        ink: center.quiet ? "white" : center.ink
        fill: center.quiet ? "#6755c8" : Qt.alpha(ink,0.08)
        onClicked: center.focusToggle()
    }
    Ink {
        y: 72
        width: center.width
        height: center.height-y
        visible: !center.groups.length
        text: center.protectedView ? qsTr("Notifications hidden for privacy") : qsTr("No Notifications")
        color: center.muted
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: 16
    }
    Flickable {
        y: 76
        width: center.width
        height: Math.max(0,center.height-y)
        contentWidth: width
        contentHeight: stack.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { width: 5 }
        Column {
            id: stack
            width: parent.width-5
            spacing: 12
            Repeater {
                model: center.groups
                Column {
                    id: group
                    required property var modelData
                    property bool unfolded: center.expanded.includes(modelData.name)
                    property bool grouped: modelData.rows.length > 1
                    width: stack.width
                    spacing: 5
                    Item {
                        visible: group.grouped && group.unfolded
                        width: parent.width
                        height: 27
                        Ink {
                            x: 6
                            width: parent.width-138
                            height: parent.height
                            color: center.ink
                            font.weight: Font.DemiBold
                            text: group.modelData.name
                        }
                        Row {
                            anchors.right: parent.right
                            CoveButton { objectName: "collapseGroup"; text: qsTr("Show Less"); ink: center.ink; onClicked: center.flip(group.modelData.name) }
                            CoveButton { text: qsTr("Clear"); ink: center.muted; onClicked: center.clearRows(group.modelData.rows.map(r=>r.id)) }
                        }
                    }
                    Repeater {
                        model: group.unfolded ? group.modelData.rows : group.modelData.rows.slice(0,1)
                        Item {
                            id: card
                            NumberAnimation on opacity { running: center.motion>0; from: .58; to: 1; duration: center.motion; easing.type: Easing.OutCubic }
                            required property var modelData
                            property bool folded: group.grouped && !group.unfolded
                            width: group.width
                            height: surface.height + (folded ? 9 : 0)
                            Repeater {
                                model: card.folded ? 2 : 0
                                Rectangle {
                                    required property int index
                                    x: 14-index*7
                                    width: card.width-x*2
                                    height: 9
                                    radius: 5
                                    y: card.height-height-index*4
                                    color: Qt.alpha(center.ink,index ? 0.095 : 0.065)
                                }
                            }
                            Rectangle {
                                id: surface
                                width: parent.width
                                height: Math.max(82,copy.height+22)
                                radius: 18
                                border.color: openButton.visualFocus ? center.ink : Qt.alpha(center.ink,0.09)
                                color: Qt.alpha(center.ink,openButton.hovered ? 0.15 : 0.096)
                                // Keep the action under the other buttons. A parent TapHandler
                                // would also observe dismiss, diagnosis and stack controls.
                                AbstractButton {
                                    id: openButton
                                    objectName: "notice-"+card.modelData.id
                                    anchors.fill: parent
                                    enabled: card.modelData.canOpen || card.folded
                                    hoverEnabled: true
                                    Accessible.name: card.modelData.canOpen ? card.modelData.title : qsTr("Show notifications")
                                    onClicked: {
                                        if (card.modelData.canOpen) center.activate(card.modelData)
                                        else if (card.folded) center.flip(group.modelData.name)
                                    }
                                    Keys.onReturnPressed: click()
                                    Keys.onEnterPressed: click()
                                }
                                Rectangle {
                                    x: 12; y: 15
                                    width: 37; height: 37; radius: 10
                                    color: appIcon.status === Image.Ready ? "transparent" : card.modelData.pid ? "#df6639" : "#357ee8"
                                    Ink { anchors.centerIn: parent; visible: appIcon.status !== Image.Ready; color: "white"; text: card.modelData.pid ? "⚠" : card.modelData.name.charAt(0).toUpperCase(); font.pixelSize: 18 }
                                    Image { id: appIcon; anchors.fill: parent; source: center.resolveIcon(card.modelData.icon); sourceSize: Qt.size(76,76) }
                                }
                                Column {
                                    id: copy
                                    x: 60; y: 10
                                    width: parent.width-x-13
                                    spacing: 2
                                    Item {
                                        height: 17; width: parent.width
                                        Ink { width: parent.width-90-(card.folded ? more.width+6 : 0); font.pixelSize: 11; color: center.muted; text: card.modelData.name }
                                        CoveButton {
                                            id: more
                                            objectName: "expandGroup"
                                            visible: card.folded
                                            anchors.right: parent.right; anchors.rightMargin: 86
                                            anchors.verticalCenter: parent.verticalCenter
                                            height: 22; radius: 11
                                            text: qsTr("Show %1").arg(group.modelData.rows.length)
                                            ink: center.ink; fill: Qt.alpha(ink,.1)
                                            onClicked: center.flip(group.modelData.name)
                                        }
                                        Ink { anchors.right: parent.right; anchors.rightMargin: 23; font.pixelSize: 11; color: center.muted; text: center.age(card.modelData.ts) }
                                    }
                                    Ink { width: parent.width; color: center.ink; text: card.modelData.title; font.weight: Font.DemiBold; maximumLineCount: group.unfolded ? 4 : 1; wrapMode: Text.Wrap }
                                    Ink { width: parent.width; visible: !!text; color: Qt.alpha(center.ink,0.86); text: center.showBody ? card.modelData.body : ""; maximumLineCount: card.folded ? 2 : 32; wrapMode: Text.Wrap }
                                    Ink {
                                        width: parent.width; color: center.muted; font.pixelSize: 11
                                        visible: center.unavailableId===card.modelData.id
                                        text: qsTr("No link or open app for this notification")
                                    }
                                    CoveButton {
                                        visible: !!card.modelData.pid && !card.folded
                                        ink: center.ink; fill: Qt.alpha(ink,.1)
                                        text: qsTr("Diagnose with AI")
                                        onClicked: center.diagnose(card.modelData.pid)
                                    }
                                }
                                CoveButton {
                                    objectName: "dismiss-"+card.modelData.id
                                    anchors.right: parent.right; anchors.rightMargin: 4; y: 4
                                    text: "×"; ink: center.muted
                                    Accessible.name: qsTr("Dismiss notification")
                                    onClicked: center.clearRows([card.modelData.id])
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
