pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import "ui/Backend.js" as Backend
import "ui" as Ui

Rectangle {
    id: stack
    required property var dock
    property var downloads: ({})
    property var pending: []
    property bool emptying: false
    property string error: ""
    readonly property bool fan: dock.options.downloadsView===1
    readonly property bool confirm: emptying || pending.length>0
    readonly property var files: downloads.files || []
    color: dock.dark ? "#ee282930" : "#f2fafaff"
    radius: 18; border.color: "#50ffffff"
    width: Math.min(fan || dock.vertical ? 248 : 394,dock.width-(dock.vertical ? dock.thickness+18 : 6))
    readonly property int columns: fan ? 1 : Math.max(1,Math.floor((width-20)/85))
    readonly property int rows: Math.max(1,Math.min(fan ? 6 : 3,Math.ceil(files.length/columns)))
    height: emptying ? 134 : confirm ? 113 : Math.min(dock.height-(dock.vertical ? 16 : dock.thickness+22),94+rows*(fan ? 44 : 84))
    function reset() { pending=[]; emptying=false; error=""; downloads={} }
    function askEmpty() {
        if (dock.host.locked || trash.running) return
        reset()
        emptying=true
        dock.contextId="cove-trash"
    }
    function open() {
        reset()
        if (!reader.running) reader.running=true
    }
    function acceptFiles(urls) {
        if (trash.running || dock.host.locked) return
        const paths=[]
        for (const url of urls) {
            const raw=String(url)
            if (!raw.startsWith("file:///") || raw.startsWith("file:////")) return
            let path
            try { path=decodeURIComponent(raw.slice(7)) } catch(e) { return }
            if (!path || path==="/" || path.length>4096 || path.includes("\0")) return
            paths.push(path)
        }
        if (!paths.length || paths.length>32) return
        reset()
        pending=paths
        dock.contextId="cove-trash"
    }
    Process {
        id: reader
        command: Backend.read(decodeURIComponent(Qt.resolvedUrl("settings_data.py").toString().replace(/^(file|qs):\/\//,"")),"downloads")
        stdout: StdioCollector { onStreamFinished: {
            if (stack.dock.contextId==="cove-downloads") {
                try { stack.downloads=JSON.parse(text) } catch(e) { stack.error=qsTr("Downloads unavailable") }
            }
        } }
    }
    Process {
        id: trash
        onExited: code=>{
            if (stack.dock.contextId!=="cove-trash") return
            if (code===0) stack.dock.contextId=""
            else stack.error=stack.emptying ? qsTr("Could not empty Trash") : qsTr("Could not move all files")
        }
    }
    // The lower edge overlaps the app row's drag margin. Absorb clicks in padding.
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
    Ui.Ink {
        x: 14; width: parent.width-28; height: 42; font.weight: Font.DemiBold
        color: stack.dock.ink
        text: stack.error || (stack.emptying ? qsTr("Empty Trash?") : stack.confirm ? qsTr("Move %1 item(s) to Trash?").arg(stack.pending.length) : qsTr("Downloads"))
    }
    Ui.Ink {
        visible: stack.confirm; x: 14; width: parent.width-28; y: 38; color: stack.dock.ink
        wrapMode: stack.emptying ? Text.Wrap : Text.NoWrap
        text: stack.emptying ? qsTr("All items in Trash will be permanently deleted. This cannot be undone.") : stack.dock.privateSession ? qsTr("File names hidden") : stack.pending.map(p=>p.split("/").pop()).join(", ")
    }
    GridView {
        id: grid
        visible: !stack.confirm
        x: 10; y: 42; width: parent.width-20; height: parent.height-90
        cellWidth: width/stack.columns
        cellHeight: stack.fan ? 44 : 84
        model: stack.files; clip: true
        delegate: Ui.CoveButton {
            id: file
            required property var modelData
            required property int index
            width: grid.cellWidth; height: grid.cellHeight
            Accessible.name: stack.dock.privateSession ? qsTr("Item %1").arg(file.index+1) : modelData.name
            contentItem: Item {
                Item {
                    x: stack.fan ? 10+Math.round(8*Math.cos(file.index*.65)) : (parent.width-width)/2
                    y: 5; width: stack.fan ? 32 : 46; height: width
                    Ui.FileSymbol { anchors.fill: parent; visible: file.modelData.folder }
                    Rectangle {
                        visible: !file.modelData.folder
                        anchors.centerIn: parent; width: parent.width*.76; height: parent.height*.94
                        radius: 5; color: "#eff5fc"; border.color: "#b4c2d0"
                        Ui.Ink {
                            anchors.centerIn: parent
                            color: "#1d5baa"; font.weight: Font.Bold; font.pixelSize: parent.width*.27
                            text: stack.dock.privateSession ? qsTr("Item %1").arg(file.index+1) : file.modelData.name.includes(".") ? file.modelData.name.split(".").pop().slice(0,4).toUpperCase() : "…"
                        }
                    }
                }
                Ui.Ink {
                    x: stack.fan ? 52 : 4; width: parent.width-x-4; y: stack.fan ? 0 : 52; height: stack.fan ? parent.height : 25
                    color: stack.dock.ink; font.pixelSize: 12; text: stack.dock.privateSession ? qsTr("Item %1").arg(file.index+1) : file.modelData.name
                    horizontalAlignment: stack.fan ? Text.AlignLeft : Text.AlignHCenter
                }
            }
            onClicked: {
                if (stack.dock.host.locked) return
                Quickshell.execDetached(["gio","open",file.modelData.path])
                stack.dock.contextId=""
            }
        }
    }
    Ui.Ink {
        anchors.centerIn: parent; visible: !stack.confirm && !grid.count
        color: stack.dock.ink; text: reader.running ? qsTr("Loading…") : qsTr("No recent items")
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter; y: parent.height-38; spacing: 10
        Ui.CoveButton { text: qsTr("Cancel"); enabled: !stack.confirm || !trash.running; ink: stack.dock.ink; onClicked: stack.dock.contextId="" }
        Ui.CoveButton {
            text: stack.emptying ? qsTr("Empty Trash") : stack.confirm ? qsTr("Move to Trash") : qsTr("Open Folder")
            enabled: !trash.running && (stack.confirm || !!stack.downloads.folder)
            fill: stack.confirm ? "#cb3440" : "#146fe1"; ink: "white"; radius: 10
            onClicked: {
                if (stack.dock.host.locked || trash.running) return
                if (stack.confirm) {
                    if (stack.dock.contextId!=="cove-trash") return
                    trash.command=stack.emptying ? ["gio","trash","--empty"] : ["gio","trash","--",...stack.pending]
                    trash.running=true
                } else {
                    Quickshell.execDetached(["gio","open",stack.downloads.folder])
                    stack.dock.contextId=""
                }
            }
        }
    }
}
