pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import Quickshell.Bluetooth
import qs.Commons
import "ui" as CoveUi

Column {
    id: page
    required property int section
    required property CoveUi.Preferences prefs
    signal visit(int index)
    signal studioReady(var view)
    signal profile(string action,var options)
    property bool pendingChanges: false
    property var info: ({})
    property var screenInfo: Quickshell.screens[0]
    readonly property var output: Pipewire.defaultAudioSink
    readonly property var input: Pipewire.defaultAudioSource
    readonly property var bt: Bluetooth.defaultAdapter
    readonly property var profiles: [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance]
    readonly property var titles: [qsTr("Wi-Fi"), qsTr("Bluetooth"), qsTr("Displays"), qsTr("Sound"), qsTr("Notifications"), qsTr("Energy")]
    readonly property var symbols: ["\uf1eb","\uf293","\uf108","\uf028","\uf0f3","\uf0e7"]
    readonly property var colors: ["#0586ff","#0586ff","#16a3ed","#f04a63","#ff414a","#27b852"]
    spacing: 12
    Loader {
        width: page.width; visible: active
        active: page.section>=18
        sourceComponent: SystemHub {
            prefs: page.prefs; section: page.section; pending: page.pendingChanges
            onVisit: index=>page.visit(index)
        }
    }
    Repeater {
        model: ({7:[18,19,22,23,26,28,35,37,41],9:[44],10:[29],12:[42],15:[30]})[page.section] || []
        Line {
            required property int modelData
            title: page.prefs.pageNames[modelData] || ""; button: "›"
            onClicked: page.visit(modelData)
        }
    }
    PwObjectTracker { objects: page.section === 13 ? [page.input,page.output].filter(o=>!!o) : [] }
    WatchedFile { id: quiet; path: Quickshell.env("HOME")+"/.local/state/omarchy/notifications/quiet.json" }
    readonly property bool dnd: {
        try { return JSON.parse(quiet.text).dnd === true } catch (e) { return false }
    }
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("settings_data.py").toString().replace(/^(file|qs):\/\//,""))
    property string problem: ""
    property string joining: ""
    property var discovery: null
    function endDiscovery() {
        if (discovery) discovery.discovering=false
        discovery=null
    }
    function refresh() {
        if (![7,9,10,12,15].includes(section)) return
        if (query.running) { retry.restart(); return }
        query.requested=section
        query.command=["python3","-B",script,String(section)]
        query.running=true
    }
    function resetPage() {
        info={}
        problem=""
        joining=""
        password.clear()
        endDiscovery()
        refresh()
    }
    Component.onCompleted: Qt.callLater(resetPage)
    onSectionChanged: Qt.callLater(resetPage)
    Component.onDestruction: endDiscovery()
    Process {
        id: query
        property int requested: -1
        stdout: StdioCollector {
            onStreamFinished: {
                if (query.requested!==page.section) return
                try { page.info=JSON.parse(text) } catch (e) { page.problem=qsTr("Unable to read device settings.") }
            }
        }
    }
    Timer { id: retry; interval: 260; onTriggered: page.refresh() }
    Process {
        id: action
        property int requested
        function run(args) {
            if (running) return
            page.problem=""
            requested=page.section
            command=args
            stdinEnabled=args.includes("--password-stdin")
            running=true
        }
        onStarted: {
            if (stdinEnabled) {
                write(password.text+"\n")
                stdinEnabled=false
                password.clear()
            }
        }
        onExited: code=>{
            if (requested!==page.section) return
            if (code!==0) page.problem=qsTr("Couldn’t apply the change. Check the connection or device and try again.")
            else page.joining=""
            retry.restart()
        }
    }
    component Heading: CoveUi.Ink {
        x: 9; width: page.width-18; height: 24
        font.weight: Font.DemiBold
        verticalAlignment: Text.AlignBottom
    }
    component Line: Rectangle {
        id: line
        property string title
        property string value
        property string button
        property bool available: true
        property bool selected: false
        signal clicked()
        width: page.width; height: 50; radius: 11; color: page.prefs.group
        CoveUi.Ink { x: 13; height: parent.height; width: line.value ? parent.width*0.41 : parent.width-control.width-28; text: line.title; font.weight: Font.Medium }
        CoveUi.Ink {
            x: parent.width*0.43; width: parent.width-x-control.width-20; height: parent.height
            horizontalAlignment: Text.AlignRight; text: line.value; color: page.prefs.muted
        }
        CoveUi.CoveButton {
            id: control
            anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
            width: visible ? implicitWidth : 0
            visible: !!line.button; enabled: !action.running && line.available; text: line.button
            fill: line.selected ? page.prefs.accent : page.prefs.track
            ink: line.selected ? page.prefs.accentText : page.prefs.ink
            onClicked: line.clicked()
        }
    }
    CoveUi.Ink { visible: !!page.problem; text: page.problem; wrapMode: Text.Wrap; width: page.width; color: "#f58064" }
    Loader {
        width: page.width
        active: page.section===16 || page.section===17
        onLoaded: page.studioReady(item)
        sourceComponent: Studio {
            prefs: page.prefs; diagnostics: page.section===17; pending: page.pendingChanges
            onRequest: (action,options)=>page.profile(action,options)
        }
    }
    Heading { visible: page.section===7; text: qsTr("About This Computer") }
    Repeater {
        model: page.section===7 ? (page.info.computer || []) : []
        Line { required property var modelData; title: modelData.name; value: modelData.value }
    }
    Heading { visible: page.section===7; text: qsTr("Desktop Profiles") }
    CoveUi.Ink {
        width: page.width; visible: page.section===7; wrapMode: Text.Wrap
        text: page.pendingChanges ? qsTr("Apply or revert changes first.") :
            qsTr("Load immediately switches appearance, wallpaper, shared Dock pins, window layout and Focus.")
        color: page.prefs.muted
    }
    Repeater {
        model: page.section===7 ? ["Work","Personal","Presentation"] : []
        Rectangle {
            id: profile
            required property string modelData
            width: page.width; height: 45; radius: 11; color: page.prefs.group
            enabled: !page.pendingChanges
            readonly property bool saved: page.prefs.savedProfiles.includes(modelData)
            CoveUi.Ink { x: 12; height: parent.height; text: profile.modelData }
            Row {
                anchors.right: parent.right; anchors.rightMargin: 10; y: 9; spacing: 8
                CoveUi.CoveButton {
                    text: profile.saved ? qsTr("Update") : qsTr("Save")
                    onClicked: page.profile("profile-save",{slot:profile.modelData})
                }
                CoveUi.CoveButton {
                    text: qsTr("Load"); enabled: profile.saved
                    fill: page.prefs.accent; ink: page.prefs.accentText
                    onClicked: page.profile("profile-load",{slot:profile.modelData})
                }
            }
        }
    }
    Heading { visible: page.section===7 && page.prefs.recent.length>0; text: qsTr("Recent Cove Changes") }
    Repeater {
        model: page.section===7 ? page.prefs.recent : []
        Row {
            id: historyRow
            required property var modelData
            width: page.width; spacing: 6
            CoveUi.Ink { width: page.width*.35; height: 36; text: historyRow.modelData.at.slice(0,16).replace("T"," ") }
            ComboBox {
                id: field
                width: page.width*.4; height: 36
                model: [qsTr("All changes")].concat(historyRow.modelData.keys)
            }
            CoveUi.CoveButton {
                text: qsTr("Undo"); fill: page.prefs.group; height: 36; enabled: !page.pendingChanges
                onClicked: page.profile("history-load",{at:historyRow.modelData.at,key:field.currentIndex ? field.currentText : ""})
            }
        }
    }
    Heading { visible: page.section===7; text: qsTr("System Settings") }
    Repeater {
        model: page.section===7 ? [[qsTr("Appearance"),0],[qsTr("Wallpaper"),3],[qsTr("Energy"),15],[qsTr("Keyboard Shortcuts"),9]] : []
        Line {
            required property var modelData
            title: modelData[0]; button: "›"
            onClicked: page.visit(modelData[1])
        }
    }
    Line { visible: page.section===9; title: qsTr("Cove shortcuts"); button: qsTr("Customize…"); onClicked: page.visit(16) }
    Heading { visible: page.section===9; text: qsTr("Keyboard Shortcuts") }
    TextField {
        id: shortcutFilter
        visible: page.section===9
        width: page.width; height: 34; leftPadding: 12
        placeholderText: qsTr("Search shortcuts"); color: page.prefs.ink; placeholderTextColor: page.prefs.muted
        background: Rectangle { radius: 12; color: page.prefs.group }
    }
    ListView {
        id: keys
        visible: page.section===9
        width: page.width; height: 4*50+3*spacing; clip: true
        snapMode: ListView.SnapToItem
        boundsBehavior: Flickable.StopAtBounds
        CoveUi.RowScroll { view: keys; step: 50+keys.spacing; duration: page.prefs.motion }
        model: page.section===9 ? (page.info.shortcuts || []).filter(b=>(b.name+" "+b.value).toLowerCase().includes(shortcutFilter.text.toLowerCase())) : []
        delegate: Line { required property var modelData; title: modelData.name; value: modelData.value }
        spacing: 3
        CoveUi.Ink { visible: !keys.count; anchors.centerIn: parent; text: qsTr("No matching shortcuts"); color: page.prefs.muted }
    }
    component Card: Rectangle {
        width: page.width
        radius: 14
        color: page.prefs.group
    }
    Card {
        visible: page.section>=10 && page.section<=15
        height: 83
        Rectangle {
            x: 16; y: 17; width: 49; height: 49; radius: 13
            color: page.colors[page.section-10] || "transparent"
            CoveUi.Ink {
                anchors.centerIn: parent
                text: page.symbols[page.section-10] || ""
                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 24; color: "white"
            }
        }
        Column {
            x: 80; width: parent.width-145
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            CoveUi.Ink { width: parent.width; text: page.titles[page.section-10] || ""; font.pixelSize: 17; font.weight: Font.DemiBold }
            CoveUi.Ink {
                width: parent.width; font.pixelSize: 12; color: page.prefs.muted
                text: {
                    switch (page.section) {
                    case 10: return page.info.available===false ? qsTr("No wireless adapter") : page.info.connected ? page.info.ssid : page.info.radio === "on" ? qsTr("Not connected") : page.info.radio === "off" ? qsTr("Off") : qsTr("Checking…")
                    case 11: return !page.bt ? qsTr("No Bluetooth adapter") : page.bt.enabled ? qsTr("On") : qsTr("Off")
                    case 12: return page.screenInfo ? page.screenInfo.name+"  ·  "+page.screenInfo.width+" × "+page.screenInfo.height : ""
                    case 13: return page.output?.description || qsTr("No output device")
                    case 14: return page.dnd ? qsTr("Do Not Disturb is on") : qsTr("Notifications allowed")
                    case 15: return UPower.onBattery ? qsTr("On battery power") : qsTr("Connected to power")
                    }
                    return ""
                }
            }
        }
        Switch {
            id: toggle
            anchors.right: parent.right; anchors.rightMargin: 13
            anchors.verticalCenter: parent.verticalCenter
            visible: [10,11,14].includes(page.section)
            enabled: !action.running && (page.section !== 10 || !!page.info.available) && (page.section!==11 || !!page.bt)
            Accessible.name: page.section === 14 ? qsTr("Do Not Disturb") : page.titles[page.section-10] || ""
            checked: page.section === 10 ? page.info.radio === "on" : page.section === 11 ? !!page.bt?.enabled : page.dnd
            onClicked: {
                if (page.section === 10) action.run(["omarchy-network-wifi","toggle","--json"])
                else if (page.section === 11) action.run(["omarchy-bluetooth-power","toggle"])
                else action.run(["omarchy-toggle-notification-silencing"])
            }
            indicator: Rectangle {
                width: 37; height: 20; radius: 10
                anchors.centerIn: parent
                color: toggle.checked ? page.prefs.accent : page.prefs.track
                Rectangle { width: 18; height: 18; radius: 9; x: toggle.checked ? 18 : 1; y: 1; color: "white" }
            }
        }
    }
    Heading { visible: page.section===15; text: qsTr("Power Mode") }
    Card {
        visible: page.section === 15
        height: 130
        Column {
            width: parent.width
            Repeater {
                model: [qsTr("Low Power"),qsTr("Automatic"),qsTr("High Power")]
                CoveUi.CoveButton {
                    id: profile
                    required property int index
                    required property string modelData
                    enabled: !action.running && (page.info.profiles || []).includes(["power-saver","balanced","performance"][index])
                    width: parent.width; height: 43
                    Accessible.name: modelData
                    onClicked: action.run(["omarchy-powerprofiles-set","autodetect",["power-saver","balanced","performance"][index]])
                    contentItem: CoveUi.Ink { text: profile.modelData; leftPadding: 8 }
                    CoveUi.Ink { x: parent.width-35; height: parent.height; text: "✓"; color: page.prefs.accent; visible: page.info.profile === ["power-saver","balanced","performance"][profile.index] }
                }
            }
        }
    }
    Card {
        visible: page.section === 12
        height: 51
        CoveUi.Ink { x: 14; height: parent.height; text: qsTr("Night Light") }
        CoveUi.CoveButton {
            anchors.right: parent.right; anchors.rightMargin: 12; y: 12
            text: page.info.enabled ? qsTr("On") : qsTr("Off")
            fill: page.info.enabled ? page.prefs.accent : page.prefs.track
            ink: page.info.enabled ? page.prefs.accentText : page.prefs.ink
            onClicked: action.run(["omarchy-shell","nightlight","toggle"])
        }
    }
    Repeater {
        model: page.section === 13 ? [page.output,page.input] : []
        Card {
            id: level
            required property var modelData
            required property int index
            height: 78
            CoveUi.Ink { x: 12; y: 10; width: parent.width-100; text: level.index ? qsTr("Input volume") : qsTr("Output volume") }
            CoveUi.CoveButton {
                anchors.right: parent.right; anchors.rightMargin: 8; y: 6
                text: level.modelData?.audio?.muted ? qsTr("Unmute") : qsTr("Mute")
                enabled: !!level.modelData?.audio
                onClicked: level.modelData.audio.muted = !level.modelData.audio.muted
            }
            CoveUi.Adjust {
                x: 14; width: parent.width-28; y: 38
                enabled: !!level.modelData?.audio
                prefs: page.prefs
                value: level.modelData?.audio?.volume ?? 0
                onMoved: level.modelData.audio.volume = value
            }
        }
    }
    Heading { visible: page.section===10 && !!page.info.wired?.length; text: qsTr("Ethernet") }
    Repeater {
        model: page.section===10 ? page.info.wired || [] : []
        Column {
            id: cable
            required property var modelData
            spacing: 4
            Line {
                title: cable.modelData.connection || cable.modelData.device
                value: cable.modelData.connected ? cable.modelData.speed_mbps+" Mbps" : qsTr("Disconnected")
                button: cable.modelData.connected ? qsTr("Disconnect") : qsTr("Connect")
                available: !!cable.modelData.carrier
                onClicked: action.run(["omarchy-network-ethernet",cable.modelData.connected ? "disconnect" : "connect",cable.modelData.device])
            }
            Line { visible: !!cable.modelData.ip; title: qsTr("IP address"); value: cable.modelData.ip || "" }
            Line { visible: !!cable.modelData.gateway; title: qsTr("Router"); value: cable.modelData.gateway || "" }
        }
    }
    Heading { visible: page.section===10; text: qsTr("DNS Provider") }
    Row {
        visible: page.section===10
        spacing: 8
        Repeater {
            model: ["DHCP","Cloudflare","Google","AliDNS"]
            CoveUi.CoveButton {
                required property string modelData
                text: modelData
                width: (page.width-24)/4; height: 32; radius: 12
                fill: page.info.provider===modelData ? page.prefs.accent : page.prefs.group
                ink: page.info.provider===modelData ? page.prefs.accentText : page.prefs.ink
                enabled: !action.running && !!page.info.provider
                onClicked: action.run(["omarchy-dns",modelData])
            }
        }
    }
    Line {
        visible: page.section===10 && page.info.radio==="on"
        title: qsTr("Wi-Fi Networks")
        value: query.running ? qsTr("Checking…") : qsTr("%1 available").arg(page.info.networks?.length || 0)
        button: qsTr("Rescan")
        onClicked: action.run(["omarchy-network-wifi","scan","--json"])
    }
    Line { visible: page.section===10 && !!page.info.connected; title: qsTr("IP address"); value: page.info.ip || ""; button: qsTr("Disconnect"); onClicked: action.run(["omarchy-network-wifi","disconnect"]) }
    Card {
        visible: page.section===10 && !!page.joining
        height: 85
        CoveUi.Ink { x: 12; y: 10; width: parent.width-25; text: qsTr("Password for %1").arg(page.joining) }
        TextField {
            id: password
            x: 12; y: 36; width: parent.width-180; height: 34
            echoMode: TextInput.Password; enabled: !action.running
            color: page.prefs.ink; background: Rectangle { radius: 8; color: page.prefs.panel }
            onAccepted: if (join.enabled) join.click()
        }
        CoveUi.CoveButton { x: parent.width-158; y: 40; text: qsTr("Cancel"); onClicked: { password.clear(); page.joining="" } }
        CoveUi.CoveButton {
            id: join
            x: parent.width-82; y: 40; width: 70; text: qsTr("Join")
            fill: page.prefs.accent; ink: page.prefs.accentText
            enabled: !action.running && !!password.text
            onClicked: action.run(["omarchy-network-wifi","connect","--password-stdin","--",page.joining])
        }
    }
    Repeater {
        model: page.section===10 ? page.info.networks || [] : []
        Line {
            required property var modelData
            title: modelData.ssid
            value: modelData.signal+"% · "+modelData.security
            button: modelData.connected ? "✓" : qsTr("Join")
            available: !modelData.connected
            onClicked: {
                password.clear()
                if (modelData.known || modelData.security==="open") action.run(["omarchy-network-wifi","connect","--",modelData.ssid])
                else { page.joining=modelData.ssid; password.forceActiveFocus() }
            }
        }
    }
    Line {
        visible: page.section===11 && !!page.bt
        title: qsTr("Devices")
        value: page.bt?.discovering ? qsTr("Scanning…") : ""
        available: !!page.bt?.enabled
        button: page.discovery ? qsTr("Stop") : qsTr("Scan")
        onClicked: {
            if (page.discovery) page.endDiscovery()
            else { page.discovery=page.bt; page.bt.discovering=true; scanTimer.restart() }
        }
    }
    Timer { id: scanTimer; interval: 20000; onTriggered: page.endDiscovery() }
    Repeater {
        model: page.section===11 && page.bt?.enabled ? Bluetooth.devices.values.filter(d=>d.name && (d.paired || d.connected || page.discovery)) : []
        Line {
            required property var modelData
            title: modelData.name
            value: modelData.connected ? qsTr("Connected") : modelData.paired ? qsTr("Paired") : ""
            button: modelData.connected ? qsTr("Disconnect") : modelData.paired ? qsTr("Connect") : qsTr("Pair")
            onClicked: action.run(["omarchy-bluetooth",modelData.connected ? "disconnect" : modelData.paired ? "connect" : "pair","--",modelData.address])
        }
    }
    Card {
        visible: page.section===12 && /^\d{1,3}%?$/.test(page.info.brightness || "")
        height: 72
        CoveUi.Ink { x: 12; y: 10; text: qsTr("Brightness") }
        CoveUi.Adjust {
            id: brightness
            x: 12; y: 34; width: parent.width-24
            prefs: page.prefs; value: (parseInt(page.info.brightness) || 0)/100
            onMoved: dimmer.restart()
        }
        Timer { id: dimmer; interval: 220; onTriggered: if (page.section===12) action.run(["omarchy-brightness-display","--no-osd",Math.max(1,Math.round(brightness.value*100))+"%"]) }
    }
    Repeater {
        model: page.section===12 ? Quickshell.screens : []
        Line { required property var modelData; title: modelData.name; value: modelData.width+" × "+modelData.height+" · "+Math.round(modelData.devicePixelRatio*100)+"%" }
    }
    Heading { visible: page.section===13; text: qsTr("Audio Devices") }
    Repeater {
        model: page.section===13 ? Pipewire.nodes.values.filter(n=>!!n.audio && !n.isStream) : []
        Line {
            required property var modelData
            title: modelData.description || modelData.name
            value: modelData.isSink ? qsTr("Output") : qsTr("Input")
            selected: modelData===page.output || modelData===page.input
            button: selected ? "✓" : qsTr("Use")
            available: !selected
            onClicked: action.run([modelData.isSink ? "omarchy-audio-output-set-default" : "omarchy-audio-input-set-default",String(modelData.id),modelData.name])
        }
    }
    Line {
        visible: page.section===15
        title: qsTr("Stay Awake"); value: page.info.stayAwake ? qsTr("Timers paused") : ""
        button: page.info.stayAwake ? qsTr("On") : qsTr("Off")
        selected: !!page.info.stayAwake
        onClicked: action.run(["omarchy-toggle-idle",page.info.stayAwake ? "allow-idle" : "stay-awake"])
    }
    Heading { visible: page.section===15; text: qsTr("When Inactive") }
    Repeater {
        model: page.section===15 ? ["saverAfter","lockAfter"] : []
        Card {
            id: idleRow
            required property string modelData
            required property int index
            height: 50
            readonly property var seconds: [...new Set([0,60,120,150,180,300,600,900,1800,3600,page.prefs[modelData]])].sort((a,b)=>a-b)
            CoveUi.Ink { x: 12; height: 50; text: idleRow.index ? qsTr("Lock screen") : qsTr("Start screen saver") }
            ComboBox {
                x: parent.width-158; y: 9; width: 146; height: 32
                model: idleRow.seconds.map(t=>t===0 ? qsTr("Never") : t%60===0 ? qsTr("%1 minutes").arg(t/60) : qsTr("%1 seconds").arg(t))
                currentIndex: idleRow.seconds.indexOf(page.prefs[idleRow.modelData])
                onActivated: i=>page.prefs[idleRow.modelData]=idleRow.seconds[i]
            }
        }
    }
    Heading { visible: page.section===14; text: qsTr("Notification Center") }
    Card {
        visible: page.section===14; height: 89
        Column {
            width: parent.width
            CoveUi.Setting { prefs: page.prefs; title: qsTr("Show message previews"); key: "noticeBodies" }
            CoveUi.Setting { prefs: page.prefs; title: qsTr("Include recent history"); detail: qsTr("Show messages from the past 24 hours"); key: "noticeHistory"; last: true }
        }
    }
    Line {
        visible: page.section===14
        title: qsTr("On-screen banners")
        button: qsTr("Dismiss All")
        onClicked: action.run(["omarchy-shell","notifications","dismissAll"])
    }
}
