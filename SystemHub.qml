pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Io
import "ui" as Ui
import "ui/Hubs.js" as Hubs

Column {
    id: hub
    required property Ui.Preferences prefs
    required property int section
    required property bool pending
    signal visit(int index)
    spacing: 10
    readonly property var meta: Hubs.meta(section) || []
    readonly property string name: meta[0] || ""
    readonly property bool live: name==="home" || name==="monitor"
    readonly property var favorites: prefs.studio.favorites || []
    readonly property var links: ({
        home:[19,20,7,22,35,41], health:[17,28,40], spaces:[16,1,6], network:[10,11],
        idle:[15,14], tweaks:[8,4,5], export:[7,16,17], bindings:[9,4,5],
        style:[0,3,2], agents:[22,33], plugins:[2,16], outputs:[12],
        software:[32,45,35], accounts:[39,23], favorites:favorites
    })[name] || []
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("desktop_settings.py").toString().replace(/^(file|qs):\/\//,""))
    objectName: "systemHub"
    property var records: []
    property string message: ""
    property var review: null
    property var history: []
    property int tab: 0
    readonly property string category: categories[tab] || ""
    readonly property var categories: name==="monitor" ? ["Resources","Cores","Sensors","Processes"] :
        name==="directory" ? ["All","Setup","Appearance","Trigger","Install","Update"] : []
    function included(row) {
        if (!category || category==="All") return true
        if (name==="directory") return row.route?.split(".")[0]===category.toLowerCase()
        if (category==="Resources") return ["Resources","Throughput"].includes(row.group)
        if (category==="Processes") return row.group==="Largest processes"
        return row.group===category
    }
    readonly property var rows: {
        const term=filter.text.trim().toLowerCase()
        return records.filter(r=>term ? [r.title,r.value,r.group,r.route].join(" ").toLowerCase().includes(term) : included(r))
    }
    function load() {
        if (!name || name==="favorites" || name==="export" || !showing) return
        if (reader.running) { reader.running=false; retry.restart(); return }
        reader.command=["python3","-B",script,name]
        reader.running=true
    }
    function reset() {
        tab=0; records=[]; review=null; message=""; history=[]
        if (filter) filter.clear()
        if (reader) reader.running=false
        if (retry) retry.restart()
    }
    onNameChanged: Qt.callLater(reset)
    readonly property bool showing: Window.window?.visible ?? true
    onShowingChanged: if (!showing) reader.running=false; else retry.restart()
    Component.onCompleted: retry.restart()
    Timer { id: retry; interval: 80; onTriggered: hub.load() }
    Process {
        id: reader
        stdout: SplitParser {
            onRead: line=>{
                try {
                    const result=JSON.parse(line)
                    if (result.error) { hub.message=result.error; return }
                    if (result.page!==hub.name) return
                    hub.records=result.rows
                    const cpu=hub.records.find(r=>r.title==="Processor")
                    if (cpu?.level!=null) hub.history=hub.history.slice(-45).concat(cpu.level)
                } catch(e) { hub.message=qsTr("Unable to read this page.") }
            }
        }
        onExited: code=>{ if (code && code!==15 && !hub.records.length) hub.message=qsTr("Some information is unavailable. Try Refresh.") }
    }
    Process {
        id: writer
        property string requested
        stdout: StdioCollector {
            onStreamFinished: {
                if (writer.requested!==hub.name) return
                try {
                    const data=JSON.parse(text)
                    if (data.error) hub.message=data.error
                    else { hub.records=data.rows; hub.message=qsTr("Saved and checked against the desktop.") }
                } catch(e) { hub.message=qsTr("Refresh to check the current value.") }
            }
        }
    }
    Rectangle {
        width: parent.width; height: hub.live ? 124 : 82; radius: 17; color: hub.prefs.group
        Rectangle {
            x: 15; y: 16; width: 48; height: 48; radius: 13
            color: hub.meta[3] || "#4488ee"
            Ui.Ink { anchors.centerIn: parent; text: hub.meta[2] || ""; color: "white"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 24 }
        }
        Column {
            x: 75; y: 20; width: parent.width-161; spacing: 3
            Ui.Ink { width: parent.width; text: hub.meta[1] || ""; color: hub.prefs.ink; font.weight: Font.DemiBold; font.pixelSize: 16 }
            Ui.Ink {
                width: parent.width; color: hub.prefs.muted; font.pixelSize: 12
                text: hub.live ? qsTr("Live · every 2 seconds") : hub.name==="favorites" ? qsTr("Star a page to keep it here") :
                    hub.name==="export" ? qsTr("Move or share preferences") : reader.running ? qsTr("Reading…") : qsTr("%1 items").arg(hub.records.length)
            }
        }
        Ui.CoveButton {
            anchors.right: parent.right; anchors.rightMargin: 12; y: 25
            visible: !hub.live && !["export","favorites"].includes(hub.name)
            height: 30; radius: 15; ink: hub.prefs.ink; fill: hub.prefs.track
            text: qsTr("Refresh"); enabled: !writer.running && !reader.running
            onClicked: hub.reset()
        }
        Row {
            visible: hub.live; x: 16; y: 77; height: 32; spacing: 2
            Repeater {
                model: 46
                Rectangle {
                    required property int index
                    width: Math.max(2,(hub.width-124)/46)
                    height: Math.max(2,32*(hub.history[index-46+hub.history.length] || 0))
                    y: 32-height; radius: 2
                    color: index>=46-hub.history.length ? hub.prefs.accent : hub.prefs.track
                }
            }
        }
    }
    Ui.Ink {
        width: parent.width; wrapMode: Text.Wrap; color: hub.prefs.muted; font.pixelSize: 12
        visible: !!text
        text: hub.message || (hub.name==="directory" ? qsTr("Search the installed menu. Open a group to review available actions in Omarchy.") :
            hub.name==="export" ? qsTr("Copy a summary without personal paths. Use Customize for Cove’s JSON import and export, or General to manage profiles.") :
            hub.name==="outputs" ? qsTr("Changes are saved by Omarchy. Check the monitor name and record the old mode first.") :
            hub.name==="style" ? qsTr("Review a palette here. Changing the system theme may replace Cove colors and wallpaper.") :
            hub.name==="defaults" ? qsTr("Choose installed applications. Use Omarchy for installation or dictation setup.") :
            hub.name==="favorites" && !hub.links.length ? qsTr("Select the star beside a page title, then Apply.") : "")
    }
    Ui.CoveButton {
        visible: hub.name==="agents"
        fill: hub.prefs.accent; ink: hub.prefs.accentText; radius: 15; height: 30
        text: qsTr("Copy read-only MCP configuration")
        onClicked: {
            Quickshell.clipboardText=JSON.stringify({mcpServers:{cove:{command:"python3",args:["-B",hub.script.replace(/desktop_settings\.py$/,"agent_settings.py")]}}},null,2)
            hub.message=qsTr("Copied. Merge the Cove entry into a compatible client to enable it.")
        }
    }
    Ui.CoveButton {
        visible: hub.name==="export"
        fill: hub.prefs.accent; ink: hub.prefs.accentText; radius: 15; height: 30
        text: qsTr("Copy Markdown summary")
        onClicked: {
            const p=hub.prefs
            Quickshell.clipboardText=["# Cove",...["appearance","dockPosition","dockSize","dockScope","glass","barStyle","rounding","border","saverAfter","lockAfter"].map(k=>"- "+k+" = "+p[k])].join("\n")
            hub.message=qsTr("Summary copied.")
        }
    }
    Grid {
        width: parent.width; columns: 2; columnSpacing: 8; rowSpacing: 7; visible: hub.links.length>0
        Repeater {
            model: hub.links
            Ui.CoveButton {
                required property int modelData
                width: (hub.width-8)/2; height: 38; radius: 12
                text: (hub.prefs.pageNames[modelData] || "")+"  ›"
                fill: hub.prefs.group; ink: hub.prefs.ink
                onClicked: hub.visit(modelData)
            }
        }
    }
    Flow {
        width: hub.width; spacing: 5; visible: hub.categories.length>0 && !filter.text
        Repeater {
            model: hub.categories
            Ui.CoveButton {
                required property string modelData
                text: modelData; radius: 14; height: 28
                ink: hub.category===modelData ? hub.prefs.accentText : hub.prefs.ink
                fill: hub.category===modelData ? hub.prefs.accent : hub.prefs.group
                onClicked: hub.tab=hub.categories.indexOf(modelData)
            }
        }
    }
    TextField {
        id: filter
        visible: hub.records.length>9 || hub.name==="directory"
        width: parent.width; height: 34; leftPadding: 13; color: hub.prefs.ink
        placeholderText: qsTr("Filter this page"); placeholderTextColor: hub.prefs.muted
        background: Rectangle { radius: 12; color: hub.prefs.group; border.color: filter.activeFocus ? hub.prefs.accent : hub.prefs.line }
    }
    Loader {
        active: !hub.rows.length && !reader.running && !["favorites","export"].includes(hub.name)
        sourceComponent: Ui.Ink {
            text: filter.text ? qsTr("No matching settings") : qsTr("No supported items found")
            color: hub.prefs.muted
        }
    }
    Repeater {
        model: hub.rows.length
        Column {
            id: row
            required property int index
            readonly property var record: hub.rows[index] || ({})
            readonly property string group: record.group || qsTr("Current settings")
            readonly property bool showGroup: !index || group!==(hub.rows[index-1]?.group || qsTr("Current settings"))
            readonly property bool editing: !!hub.review && !!record.key && hub.review.key===record.key
            width: hub.width; spacing: 6
            Ui.Ink {
                visible: row.showGroup
                height: 24; leftPadding: 5; width: parent.width
                text: row.group; color: hub.prefs.muted; font.weight: Font.DemiBold; font.pixelSize: 12
            }
            Rectangle {
                width: parent.width
                height: row.editing ? 119 : row.record.route ? 74 : row.record.level!=null ? 57 : 47
                radius: 12; color: hub.prefs.group
                border.color: row.editing ? hub.prefs.accent : "transparent"
                Ui.Ink {
                    x: 13; y: row.record.route ? 9 : 0
                    width: row.record.route ? parent.width-100 : parent.width*.44-16
                    height: row.record.route ? 19 : 43; text: row.record.title || ""
                    color: hub.prefs.ink; font.weight: Font.Medium
                }
                Ui.Ink {
                    x: row.record.route ? 13 : parent.width*.44; y: row.record.route ? 30 : 0
                    width: parent.width-x-(action.visible ? 93 : 14)
                    height: row.record.route ? 35 : 43
                    visible: !pickerSlot.active && !row.record.colors
                    wrapMode: Text.Wrap; maximumLineCount: 2
                    horizontalAlignment: row.record.route ? Text.AlignLeft : Text.AlignRight
                    font.pixelSize: 12; text: String(row.record.value || ""); color: hub.prefs.muted
                    ToolTip.visible: valueHover.hovered && truncated
                    ToolTip.text: text
                    HoverHandler { id: valueHover }
                }
                Rectangle {
                    x: 13; height: 5; y: 40; radius: 3; width: parent.width-26
                    visible: row.record.level!=null; color: hub.prefs.track
                    Rectangle {
                        width: parent.width*(row.record.level || 0); height: 5; radius: 3; color: hub.prefs.accent
                        Behavior on width { NumberAnimation { duration: hub.prefs.motion; easing.type: Easing.OutCubic } }
                    }
                }
                Rectangle {
                    visible: !!row.record.colors; anchors.right: parent.right; anchors.rightMargin: 10
                    y: 6; height: 35; width: parent.width*.5; radius: 10; color: row.record.colors?.background || "transparent"
                    Ui.Ink { x: 12; height: parent.height; text: "Aa   123"; color: row.record.colors?.foreground || "transparent"; font.weight: Font.DemiBold }
                    Rectangle { x: parent.width-36; y: 8; width: 20; height: 20; radius: 10; color: row.record.colors?.accent || "transparent" }
                }
                Ui.CoveButton {
                    id: action
                    visible: !!(row.record.route || row.record.edit || row.record.target)
                    enabled: !hub.pending && !writer.running
                    anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                    fill: hub.prefs.track; ink: hub.prefs.ink; height: 28; radius: 14
                    text: row.record.edit ? qsTr("Edit…") : qsTr("Open  ›")
                    onClicked: {
                        if (row.record.route) Quickshell.execDetached(["omarchy-menu","summon",row.record.route])
                        else if (row.record.edit) Quickshell.execDetached(["omarchy-launch-editor",row.record.edit])
                        else if (row.record.target) Quickshell.execDetached(["xdg-open",row.record.target])
                    }
                }
                Loader {
                    id: pickerSlot
                    active: (row.record.choices?.length || 0)>1
                    anchors.right: parent.right; anchors.rightMargin: 10; y: 7; height: 32; width: parent.width*.54
                    sourceComponent: ComboBox {
                    model: row.record.choices || []
                    enabled: !hub.pending && !writer.running
                    Accessible.name: row.record.title || ""
                    currentIndex: model.indexOf(row.editing ? hub.review.value : row.record.value)
                    onActivated: i=>{
                        hub.review=i ? {key:row.record.key,previous:row.record.value,value:model[i]} : null
                        currentIndex=Qt.binding(()=>model.indexOf(row.editing ? hub.review.value : row.record.value))
                    }
                    }
                }
                Ui.Ink {
                    x: 13; y: 44; width: parent.width-26; height: 29
                    visible: row.editing; color: hub.prefs.muted
                    text: row.editing ? qsTr("Current  %1    →    %2").arg(row.record.value).arg(hub.review.value) : ""
                }
                Row {
                    visible: row.editing; spacing: 8; y: 77
                    anchors.right: parent.right; anchors.rightMargin: 10
                    Ui.CoveButton {
                        height: 30; radius: 15; text: qsTr("Cancel")
                        ink: hub.prefs.ink; fill: hub.prefs.track; onClicked: hub.review=null
                    }
                    Ui.CoveButton {
                        height: 30; radius: 15; text: qsTr("Apply now")
                        fill: hub.prefs.accent; ink: hub.prefs.accentText; enabled: !hub.pending && !writer.running
                        onClicked: {
                            const choice=hub.review
                            writer.requested=hub.name
                            writer.command=["python3","-B",hub.script,hub.name,choice.key,choice.previous,choice.value]
                            hub.message=qsTr("Applying…")
                            hub.review=null
                            writer.running=true
                        }
                    }
                }
            }
        }
    }
}
