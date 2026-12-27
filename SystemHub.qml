pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Io
import "ui" as Ui
import "ui/Hubs.js" as Hubs

Column {
    id: hub
    objectName: "systemHub"
    required property Ui.Preferences prefs
    required property int section
    required property bool pending
    property bool writing: false
    readonly property var meta: Hubs.meta(section) || []
    readonly property string name: meta[0] || ""
    readonly property bool live: name === "monitor"
    readonly property bool showing: visible && (Window.window?.visible ?? true)
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("desktop_settings.py").toString().replace(/^(file|qs):\/\//,""))
    spacing: 10

    property var records: []
    property string message: ""
    property var review: null
    property var history: []
    property int tab: 0
    property string term: ""
    property int offset: 0
    readonly property int batch: 20
    readonly property var rows: records.filter(r => {
        if (term) return [r.title,r.value,r.group].join(" ").toLowerCase().includes(term)
        if (!live) return true
        if (!tab) return r.group === "Resources" || r.group === "Throughput"
        return r.group === ["","Cores","Sensors","Largest processes"][tab]
    })
    // Keep repeating models numeric so a new sample updates existing delegates.
    readonly property int start: Math.min(offset, Math.max(0, Math.floor((rows.length-1)/batch)*batch))
    readonly property var shown: rows.slice(start, start+batch)
    readonly property bool hasChoices: shown.some(r => r.choices?.length > 1 || r.edit || r.target)

    function groupName(row) { return row?.group || "Current settings" }
    function setRecords(items) {
        records = items.filter(r => !r.route)
        if (live) {
            const cpu = records.find(r => r.title === "Processor")
            if (cpu?.level != null) history = history.slice(-45).concat(cpu.level)
        }
    }
    function load() {
        if (!name || !showing || writing) return
        if (reader.running) { reader.running = false; retry.restart(); return }
        reader.requested = name
        reader.command = ["python3","-B",script,name]
        reader.running = true
    }
    function reset() {
        reader.running = false
        records = []
        review = null
        history = []
        message = ""
        tab = 0
        term = ""
        offset = 0
        retry.restart()
    }
    onNameChanged: if (retry) reset()
    onShowingChanged: {
        if (!reader || !retry) return
        if (!showing) reader.running = false
        else if (live || !records.length) retry.restart()
    }
    Component.onCompleted: retry.restart()
    Timer { id: retry; interval: 1; onTriggered: hub.load() }
    Process {
        id: reader
        property string requested
        stdout: SplitParser {
            onRead: line => {
                if (reader.requested !== hub.name) return
                try {
                    const result = JSON.parse(line)
                    if (result.error) { hub.message = result.error; return }
                    if (result.page === hub.name) hub.setRecords(result.rows)
                } catch(e) { hub.message = qsTr("Unable to read these settings.") }
            }
        }
        onExited: code => {
            if (code && code !== 15 && reader.requested === hub.name && !hub.message && hub.showing)
                hub.message = qsTr("Couldn’t load the current values. Try Refresh.")
        }
    }
    Process {
        id: writer
        onExited: hub.writing=false
        property string requested
        stdout: StdioCollector {
            onStreamFinished: {
                if (writer.requested !== hub.name) return
                try {
                    const data = JSON.parse(text)
                    if (data.error) hub.message = data.error
                    else {
                        hub.setRecords(data.rows)
                        hub.message = qsTr("Saved and checked against the desktop.")
                    }
                } catch(e) { hub.message = qsTr("Refresh to check the current value.") }
            }
        }
    }

    component Action: Ui.CoveButton {
        radius: 8; height: 28
        ink: hub.prefs.ink; fill: hub.prefs.track
    }
    component Note: Ui.Ink {
        width: parent.width; leftPadding: 4; rightPadding: 4
        color: hub.prefs.muted; font.pixelSize: 12
        wrapMode: Text.Wrap
    }

    Loader {
        width: parent.width; active: hub.live
        sourceComponent: Column {
            spacing: 10
            Rectangle {
                color: hub.prefs.group; radius: 11; width: parent.width; height: 83
                Ui.Ink {
                    x: 12; y: 8; text: qsTr("Processor usage"); color: hub.prefs.ink
                }
                Ui.Ink {
                    anchors.right: parent.right; anchors.rightMargin: 12; y: 8
                    color: hub.prefs.muted; font.pixelSize: 12
                    text: qsTr("Every 2 seconds")
                }
                Row {
                    x: 12; y: 33; height: 38; width: parent.width-24; spacing: 2
                    Repeater {
                        model: 46
                        Rectangle {
                            required property int index
                            readonly property int sample: index - 46 + hub.history.length
                            width: Math.max(1,(parent.width-90)/46)
                            height: Math.max(2,parent.height*(hub.history[sample] || 0))
                            y: parent.height-height; radius: 2
                            color: sample >= 0 ? hub.prefs.accent : hub.prefs.track
                        }
                    }
                }
            }
            Rectangle {
                width: parent.width; height: 32; color: hub.prefs.track; radius: 9
                Row {
                    x: 3; y: 3; width: parent.width-6
                    Repeater {
                        model: [qsTr("Resources"),qsTr("Cores"),qsTr("Sensors"),qsTr("Processes")]
                        Ui.CoveButton {
                            required property int index
                            required property string modelData
                            width: parent.width/4; height: 26; radius: 7
                            text: modelData; ink: hub.prefs.ink
                            fill: hub.tab === index ? hub.prefs.panel : "transparent"
                            Accessible.checked: hub.tab === index
                            onClicked: { hub.tab = index; hub.offset = 0 }
                        }
                    }
                }
            }
        }
    }
    Loader {
        active: !hub.live && (hub.records.length > 12 || !!hub.term)
        width: parent.width
        sourceComponent: TextField {
            height: 32; leftPadding: 12; color: hub.prefs.ink; maximumLength: 80
            placeholderText: qsTr("Filter list"); placeholderTextColor: hub.prefs.muted
            enabled: !hub.writing && !hub.review
            background: Rectangle {
                radius: 9; color: hub.prefs.group
                border.color: parent.activeFocus ? hub.prefs.accent : hub.prefs.line
            }
            onTextChanged: { hub.term = text.trim().toLowerCase(); hub.offset = 0 }
        }
    }
    Loader {
        active: hub.rows.length > hub.batch
        width: parent.width
        sourceComponent: Item {
            implicitHeight: 28
            Ui.Ink {
                x: 4; height: parent.height; color: hub.prefs.muted
                text: qsTr("%1–%2 of %3").arg(hub.start+1).arg(hub.start+hub.shown.length).arg(hub.rows.length)
            }
            Row {
                anchors.right: parent.right; spacing: 6
                Action {
                    text: qsTr("Previous")
                    enabled: hub.start > 0 && !hub.review && !hub.writing
                    onClicked: hub.offset = hub.start-hub.batch
                }
                Action {
                    text: qsTr("Next")
                    enabled: hub.start+hub.batch < hub.rows.length && !hub.review && !hub.writing
                    onClicked: hub.offset = hub.start+hub.batch
                }
            }
        }
    }
    Note {
        visible: !!text
        text: hub.message || (hub.pending && hub.hasChoices ? qsTr("Apply or revert your Cove changes before editing these settings.") :
              hub.name === "system" ? qsTr("To install updates, press Super + Space and choose Update.") :
              hub.name === "outputs" ? qsTr("Check the display name and note the current mode before applying a change.") :
              hub.name === "style" ? qsTr("Changing the system font can affect other apps.") : "")
    }
    Note {
        visible: !hub.shown.length && !hub.message
        text: hub.term ? qsTr("No matches. Try another name.") :
              !hub.records.length && (reader.running || retry.running) ? qsTr("Reading current values…") :
              hub.name === "outputs" ? qsTr("No connected displays were detected.") :
              hub.name === "hooks" ? qsTr("No automation hooks are configured.") :
              hub.name === "startup" ? qsTr("No login items are configured.") :
              hub.live && hub.tab === 2 ? qsTr("No temperature sensors reported a reading.") :
              qsTr("No information is available for this device.")
    }

    Column {
        width: parent.width
        Repeater {
            model: hub.shown.length
            Column {
                id: row
                required property int index
                width: hub.width
                readonly property var record: hub.shown[index] || ({})
                readonly property string group: hub.groupName(record)
                readonly property bool first: !index || group !== hub.groupName(hub.shown[index-1])
                readonly property bool last: index === hub.shown.length-1 || group !== hub.groupName(hub.shown[index+1])
                readonly property bool editing: !!record.key && hub.review?.key === record.key
                readonly property bool selectable: (record.choices?.length || 0) > 1
                readonly property bool opens: !!(record.edit || record.target)
                Ui.Ink {
                    visible: row.first && !!row.group && row.group !== "Current settings"
                    height: row.index ? 40 : 26; topPadding: row.index ? 14 : 0
                    leftPadding: 6; width: parent.width
                    text: row.group; color: hub.prefs.ink; font.weight: Font.DemiBold
                }
                Rectangle {
                    width: parent.width
                    readonly property real lineHeight: Math.max(42,title.implicitHeight+16,control.height+10)
                    height: lineHeight + meter.height + confirmation.height
                    topLeftRadius: row.first ? 11 : 0
                    topRightRadius: topLeftRadius
                    bottomLeftRadius: row.last ? 11 : 0
                    bottomRightRadius: bottomLeftRadius
                    color: hub.prefs.group
                    Ui.Ink {
                        id: title
                        x: 12; width: control.x-x-8; height: parent.lineHeight
                        text: row.record.title || ""; color: hub.prefs.ink
                        wrapMode: Text.Wrap
                    }
                    Loader {
                        id: control
                        width: parent.width * (row.opens ? .66 : .53)
                        x: parent.width-width-12
                        y: (parent.lineHeight-height)/2
                        sourceComponent: row.selectable ? picker : row.record.colors ? swatch : row.opens ? file : value
                    }
                    Component {
                        id: value
                        Ui.Ink {
                            text: String(row.record.value ?? "")
                            horizontalAlignment: Text.AlignRight
                            color: hub.prefs.muted; wrapMode: Text.Wrap
                        }
                    }
                    Component {
                        id: file
                        Item {
                            implicitHeight: Math.max(openFile.height,path.implicitHeight)
                            Ui.Ink {
                                id: path
                                width: openFile.x-8; height: parent.height
                                wrapMode: Text.Wrap; color: hub.prefs.muted; font.pixelSize: 12
                                horizontalAlignment: Text.AlignRight; text: row.record.value || ""
                            }
                            Action {
                                id: openFile
                                enabled: !hub.pending && !hub.writing && !hub.review
                                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                text: row.record.edit ? qsTr("Edit…") : qsTr("Open")
                                Accessible.name: text+" "+title.text
                                onClicked: {
                                    if (row.record.edit) Quickshell.execDetached(["omarchy-launch-editor",row.record.edit])
                                    else if (row.record.target) Quickshell.execDetached(["xdg-open",row.record.target])
                                }
                            }
                        }
                    }
                    Component {
                        id: swatch
                        Rectangle {
                            implicitHeight: 30; radius: 7
                            color: row.record.colors?.background || "transparent"
                            Ui.Ink {
                                x: 10; height: parent.height; text: "Aa   123"
                                color: row.record.colors?.foreground || "transparent"; font.weight: Font.DemiBold
                            }
                            Rectangle {
                                x: parent.width-26; y: 6; width: 18; height: 18; radius: 9
                                color: row.record.colors?.accent || "transparent"
                            }
                        }
                    }
                    Component {
                        id: picker
                        ComboBox {
                            id: choice
                            objectName: "choice-"+row.record.key
                            implicitHeight: 30
                            model: row.record.choices || []
                            enabled: !hub.pending && !hub.writing && (!hub.review || row.editing)
                            Accessible.name: title.text
                            readonly property string selected: row.editing ? hub.review?.value ?? "" : row.record.value ?? ""
                            currentIndex: model.indexOf(selected)
                            onActivated: i => {
                                hub.review = model[i] !== row.record.value ?
                                    {key:row.record.key,previous:row.record.value,value:model[i]} : null
                                currentIndex = Qt.binding(() => model.indexOf(selected))
                            }
                            leftPadding: 4; rightPadding: 19
                            background: Rectangle {
                                radius: 7; color: choice.hovered ? hub.prefs.track : "transparent"
                                border.width: choice.visualFocus ? 2 : 0; border.color: hub.prefs.accent
                            }
                            contentItem: Ui.Ink {
                                text: choice.displayText; color: hub.prefs.ink
                                horizontalAlignment: Text.AlignRight
                            }
                            indicator: Ui.Chevron { ink: hub.prefs.muted; anchors.rightMargin: -3 }
                            delegate: ItemDelegate {
                                id: option
                                required property string modelData
                                required property int index
                                width: choice.width; highlighted: choice.highlightedIndex === index
                                contentItem: Ui.Ink { text: option.modelData; wrapMode: Text.Wrap }
                            }
                        }
                    }
                    Loader {
                        id: meter
                        x: 12; width: parent.width-24; y: parent.lineHeight
                        active: row.record.level != null
                        sourceComponent: Item {
                            implicitHeight: 13
                            Rectangle {
                                width: parent.width; height: 4; radius: 2; color: hub.prefs.track
                                Rectangle {
                                    width: parent.width*(row.record.level || 0); height: 4; radius: 2; color: hub.prefs.accent
                                    Behavior on width { NumberAnimation { duration: hub.prefs.motion; easing.type: Easing.OutCubic } }
                                }
                            }
                        }
                    }
                    Loader {
                        id: confirmation
                        active: row.editing
                        x: 10; y: parent.lineHeight; width: parent.width-20
                        sourceComponent: Column {
                            spacing: 8; bottomPadding: 10
                            Note {
                                text: qsTr("%1 → %2").arg(row.record.value || "").arg(hub.review?.value || "")
                                horizontalAlignment: Text.AlignRight
                            }
                            Row {
                                spacing: 8; anchors.right: parent.right
                                Action { text: qsTr("Cancel"); onClicked: hub.review = null }
                                Action {
                                    objectName: "confirmNative"
                                    text: qsTr("Apply now")
                                    fill: hub.prefs.accent; ink: hub.prefs.accentText
                                    enabled: !hub.pending && !hub.writing
                                    onClicked: {
                                        const proposal = hub.review
                                        writer.requested = hub.name
                                        writer.command = ["python3","-B",hub.script,hub.name,proposal.key,proposal.previous,proposal.value]
                                        hub.message = qsTr("Applying…")
                                        hub.writing = true
                                        writer.running = true
                                        hub.review = null
                                    }
                                }
                            }
                        }
                    }
                    Rectangle {
                        visible: !row.last
                        x: 12; width: parent.width-24; height: 1
                        anchors.bottom: parent.bottom; color: hub.prefs.line
                    }
                }
            }
        }
    }
    Row {
        anchors.right: parent.right; spacing: 8
        Loader {
            active: hub.name === "agents"
            sourceComponent: Action {
                text: qsTr("Copy read-only MCP configuration")
                onClicked: {
                    const adapter = hub.script.replace(/desktop_settings\.py$/,"agent_settings.py")
                    Quickshell.clipboardText = JSON.stringify({mcpServers:{cove:{command:"python3",args:["-B",adapter]}}},null,2)
                    hub.message = qsTr("Copied. Merge the Cove entry into a compatible client to enable it.")
                }
            }
        }
        Action {
            visible: (!hub.live || !reader.running)
            text: qsTr("Refresh")
            enabled: !hub.writing && !reader.running && !hub.review
            onClicked: hub.reset()
        }
    }
}
