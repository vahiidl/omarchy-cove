pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic

FocusScope {
    id: page
    required property color ink
    required property color accent
    required property var rows
    required property var entries
    required property bool protectedView
    signal back()
    signal paste()
    signal copy(string value)
    signal changed(var items)
    signal toggleMedia()
    readonly property color tint: Qt.alpha(ink,.09)
    property string message: ""
    function add(values,files) {
        if (protectedView) return
        const batch=[]
        for (const raw of values.slice(0,10)) {
            const value=String(raw)
            if (!value.trim() || value.length>8192 || (files && !/^file:\/\/\/[^\r\n\0]+$/.test(value))) continue
            let title=value
            if (files) {
                try { title=decodeURIComponent(value.split("/").pop()) || value } catch(e) { continue }
            }
            batch.push({file:files,value,title:title.replace(/\s+/g," ").slice(0,140)})
        }
        if (!batch.length) { message=qsTr("Use local files or up to 8,192 characters."); return }
        const all=batch.concat(entries)
        changed(all.filter((r,i)=>all.findIndex(v=>r.file===v.file && v.value===r.value)===i).slice(0,10))
        message=""
    }
    Keys.onEscapePressed: back()
    CoveButton {
        focus: true; text: qsTr("‹  Back"); ink: page.ink; fill: page.tint
        width: 78; height: 30; radius: 15; onClicked: page.back()
    }
    Ink {
        height: 30; anchors.horizontalCenter: parent.horizontalCenter
        text: qsTr("Activity"); font.pixelSize: 16; font.weight: Font.DemiBold; color: page.ink
    }
    Flickable {
        anchors.fill: parent; anchors.topMargin: 42
        clip: true; contentWidth: width; contentHeight: body.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {}
        Column {
            id: body; width: parent.width; spacing: 9
            Repeater {
                model: page.rows
                Rectangle {
                    id: activity
                    required property var modelData
                    color: page.tint; width: body.width; height: 58; radius: 17
                    Rectangle {
                        x: 13; y: 14; width: 4; height: 30; radius: 2; color: activity.modelData.color
                    }
                    Column {
                        x: 28; y: 10; width: parent.width-(activity.modelData.media ? 90 : 42)
                        Ink { width: parent.width; height: 17; text: activity.modelData.label; color: Qt.alpha(page.ink,.7); font.pixelSize: 12 }
                        Ink { width: parent.width; height: 21; text: activity.modelData.title; color: page.ink; font.weight: Font.DemiBold }
                    }
                    CoveButton {
                        anchors.right: parent.right; anchors.rightMargin: 12; y: 12; height: 34; width: 34; radius: 17
                        visible: !!activity.modelData.media; text: activity.modelData.playing ? "Ⅱ" : "▶"; ink: page.ink; fill: page.tint
                        Accessible.name: qsTr("Play or pause"); enabled: !!activity.modelData.control; onClicked: page.toggleMedia()
                    }
                }
            }
            Row {
                visible: !page.protectedView
                width: parent.width; spacing: 6
                Ink { width: parent.width-195; height: 32; color: page.ink; text: qsTr("Shelf"); leftPadding: 6; font.weight: Font.DemiBold; font.pixelSize: 15 }
                CoveButton { width: 118; height: 32; radius: 16; text: qsTr("Add clipboard"); ink: "white"; fill: page.accent; onClicked: page.paste() }
                CoveButton { width: 65; height: 32; radius: 16; text: qsTr("Clear"); ink: page.ink; fill: page.tint; enabled: !!page.entries.length; onClicked: { page.changed([]); page.message="" } }
            }
            Rectangle {
                visible: !page.protectedView; radius: 15; height: 66; width: parent.width
                color: target.containsDrag ? Qt.alpha(page.accent,.35) : Qt.alpha(page.ink,.04)
                border.color: target.containsDrag ? page.accent : Qt.alpha(page.ink,.18)
                Ink {
                    anchors.centerIn: parent; width: parent.width-18; horizontalAlignment: Text.AlignHCenter
                    text: page.message || qsTr("Drop files or text here. Drag out to share.\nUp to 10 items, cleared when locked or sharing.")
                    color: Qt.alpha(page.ink,.78); font.pixelSize: 12
                }
                DropArea {
                    id: target; anchors.fill: parent
                    onEntered: drag=>{ drag.accepted=drag.hasUrls || drag.hasText }
                    onDropped: drop=>{
                        if (drop.hasUrls) page.add(Array.from(drop.urls),true)
                        else if (drop.hasText) page.add([drop.text],false)
                        drop.accept(Qt.CopyAction)
                    }
                }
            }
            Repeater {
                model: page.protectedView ? [] : page.entries
                Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    width: body.width; height: 42; radius: 12; color: page.tint
                    Ink {
                        x: 12; width: parent.width-102; height: 42; color: page.ink
                        text: (row.modelData.file ? "↗   " : "¶   ")+row.modelData.title
                        Drag.dragType: Drag.Automatic
                        Drag.supportedActions: Qt.CopyAction
                        Drag.mimeData: row.modelData.file ? ({"text/uri-list":row.modelData.value+"\r\n"}) : ({"text/plain":row.modelData.value})
                        Drag.active: handle.active && !page.protectedView
                        DragHandler { id: handle; target: null }
                    }
                    CoveButton {
                        x: parent.width-90; y: 6; height: 30; width: 52; radius: 15; ink: page.ink; text: qsTr("Copy")
                        onClicked: { page.copy(row.modelData.value); page.message=qsTr("Copied to clipboard") }
                    }
                    CoveButton {
                        x: parent.width-38; y: 6; height: 30; width: 30; radius: 15; ink: page.ink; text: "×"; Accessible.name: qsTr("Remove")
                        onClicked: page.changed(page.entries.filter((r,i)=>i!==row.index))
                    }
                }
            }
        }
    }
}
