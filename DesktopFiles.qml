pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Qt.labs.folderlistmodel
import "ui/Backend.js" as Backend
import "ui" as Ui

PanelWindow {
    id: desktop
    required property var host
    screen: Quickshell.screens[0]
    anchors { right: true; top: true; bottom: true }
    margins { top: 20; bottom: 82; right: 12 }
    implicitWidth: 114; exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "cove-files"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    color: "transparent"
    property var entries: []
    property string folder: ""
    property string stack: ""
    property var selected: null
    property bool preview: false
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("settings_data.py").toString().replace(/^(file|qs):\/\//,""))
    Process {
        id: read
        command: Backend.read(desktop.script, "desktop")
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const state=JSON.parse(text)
                    desktop.folder=state.folder
                    desktop.entries=state.files
                } catch(e) { desktop.entries=[] }
            }
        }
    }
    FolderListModel {
        folder: desktop.folder
        onCountChanged: reload.restart()
        onDataChanged: reload.restart()
    }
    Timer { id: reload; interval: 450; onTriggered: if (!read.running) read.running=true }
    readonly property var items: {
        if (!host.studio.stacks) return entries
        if (stack) return [{stack:"",name:qsTr("‹  All Stacks")}].concat(entries.filter(e=>e.group===stack))
        return Array.from(new Set(entries.map(e=>e.group))).map(g=>({stack:g,name:g+"  ("+entries.filter(e=>e.group===g).length+")"}))
    }
    function look() { if (selected?.url) preview=!preview }
    ListView {
        id: files; focus: true; clip: true; anchors.fill: parent; model: desktop.items; spacing: 6
        Keys.onSpacePressed: desktop.look()
        Keys.onEscapePressed: { desktop.preview=false; desktop.stack="" }
        Keys.onReturnPressed: if (currentItem) currentItem.openItem()
        onCurrentIndexChanged: desktop.selected=desktop.items[currentIndex] || null
        delegate: Rectangle {
            id: file
            required property int index
            required property var modelData
            width: files.width; height: 94; radius: 12
            color: desktop.selected?.url && desktop.selected.url===modelData.url ? "#952476e4" : mouse.containsMouse ? "#40333945" : "transparent"
            function openItem() {
                if (desktop.host.locked) return
                if (modelData.url) Quickshell.execDetached(["gio","open",modelData.url])
                else desktop.stack=modelData.stack
            }
            Rectangle {
                visible: thumb.status!==Image.Ready; width: 38; height: 48; radius: 5; y: 4
                anchors.horizontalCenter: parent.horizontalCenter; color: file.modelData.url ? "#f8f8ff" : "#51adfc"
                Ui.Ink { anchors.centerIn: parent; color: "#315581"; font.weight: Font.Bold; font.pixelSize: 10; text: file.modelData.url ? file.modelData.name.split(".").pop().slice(0,4).toUpperCase() : "≡" }
            }
            Image {
                id: thumb
                y: 3; anchors.horizontalCenter: parent.horizontalCenter
                width: 52; height: 52; asynchronous: true; sourceSize.width: 112; fillMode: Image.PreserveAspectFit
                source: file.modelData.image ? file.modelData.url : Quickshell.iconPath(file.modelData.icon || "folder",true)
            }
            Ui.Ink {
                y: 56; width: parent.width; height: 36; text: file.modelData.name
                color: "white"; style: Text.Outline; styleColor: "#88000000"
                wrapMode: Text.WrapAnywhere; maximumLineCount: 2; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 12
            }
            MouseArea {
                id: mouse; anchors.fill: parent; hoverEnabled: true
                onClicked: {
                    files.forceActiveFocus(); files.currentIndex=file.index; desktop.selected=file.modelData
                    if (!file.modelData.url) file.openItem()
                }
                onDoubleClicked: if (file.modelData.url) file.openItem()
            }
        }
    }
    LazyLoader {
        active: desktop.preview && !!desktop.selected?.url && !desktop.host.locked
        PanelWindow {
            id: look
            screen: desktop.screen; implicitWidth: Math.min(780,screen.width-70); implicitHeight: Math.min(580,screen.height-100)
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "cove-quick-look"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"
            Rectangle {
                anchors.fill: parent; radius: 23; color: "#f223252c"; border.color: "#55ffffff"; focus: true
                Keys.onEscapePressed: desktop.preview=false
                Keys.onSpacePressed: desktop.preview=false
                Ui.Ink { x: 21; y: 15; width: parent.width-95; text: desktop.selected?.name || ""; font.weight: Font.Bold; color: "white" }
                Ui.CoveButton { x: parent.width-48; y: 10; text: "×"; ink: "white"; onClicked: desktop.preview=false }
                Image {
                    anchors.fill: parent; anchors.margins: 46; fillMode: Image.PreserveAspectFit
                    asynchronous: true; sourceSize.width: 1500
                    source: desktop.selected?.image ? desktop.selected.url : ""
                }
                Ui.Ink {
                    id: description; anchors.fill: parent; anchors.margins: 44
                    visible: !desktop.selected?.image; wrapMode: Text.WrapAnywhere; clip: true
                    color: "white"; verticalAlignment: Text.AlignTop
                    text: desktop.selected?.detail || ""
                }
            }
        }
    }
}
