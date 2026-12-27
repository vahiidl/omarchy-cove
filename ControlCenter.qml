pragma ComponentBehavior: Bound
import QtQuick
import "ui/Backend.js" as Backend
import QtQuick.Controls.Basic
import qs.Commons
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Bluetooth
import "ui" as CoveUi

Item {
    id: center
    implicitHeight: dashboard.implicitHeight
    clip: true
    readonly property color accent: studio.panelAccent || "#147ffa"
    function duration(ms) { return studio.reduceMotion ? 0 : Style.duration(ms) }
    property bool activity: false
    property bool lastActivity: false
    property var shelf: []
    signal shelfChangedByUser(var items)
    property real detail: audioPicker || activity ? 1 : 0
    onActivityChanged: {
        if (activity) { lastActivity=true; activityPage.message=""; activityPage.forceActiveFocus() }
        else activityButton.forceActiveFocus()
    }
    WatchedFile {
        id: deadline
        path: center.activity && center.quiet ? Quickshell.env("HOME")+"/.local/state/omarchy/cove/focus-until" : ""
    }
    property real clock: Date.now()
    Timer {
        repeat: true; running: center.activity && center.quiet; triggeredOnStart: true; interval: 1000
        onTriggered: center.clock=Date.now()
    }
    Process {
        id: upcoming
        property var rows: []
        command: Backend.read(decodeURIComponent(Qt.resolvedUrl("settings_data.py").toString().replace(/^(file|qs):\/\//,"")),"agenda")
        stdout: StdioCollector {
            onStreamFinished: {
                const list=center.read(text)
                upcoming.rows=!center.protectedView && center.activity && Array.isArray(list) ? list : []
            }
        }
    }
    Timer {
        running: center.activity && !center.protectedView; triggeredOnStart: true; repeat: true; interval: 60000
        onRunningChanged: if (!running) upcoming.rows=[]
        onTriggered: upcoming.running=true
    }
    CoveUi.Activity {
        id: activityPage
        visible: center.lastActivity && (center.detail>0 || center.activity)
        enabled: center.activity
        width: center.width; height: center.height; x: Math.round((1-center.detail)*width)
        ink: center.ink; accent: center.accent; protectedView: center.protectedView
        entries: protectedView || !visible ? [] : center.shelf
        onChanged: items=>{ if (!protectedView) center.shelfChangedByUser(items) }
        onBack: center.activity=false
        onPaste: if (!protectedView) add([Quickshell.clipboardText],false)
        onCopy: value=>{ if (!protectedView) Quickshell.clipboardText=value }
        onToggleMedia: if (!protectedView && center.player?.canTogglePlaying) center.player.togglePlaying()
        rows: {
            if (!visible) return []
            const feed=[]
            if (center.recording) feed.push({label:qsTr("Recording"),title:Math.floor(center.elapsed/60)+":"+("0"+center.elapsed%60).slice(-2),color:"#ff453a"})
            if (center.quiet) {
                const minutes=Math.ceil((Number(deadline.text)-center.clock)/60000)
                feed.push({label:qsTr("Focus"),title:minutes>0 ? qsTr("%1 min left").arg(minutes) : qsTr("Do Not Disturb"),color:"#9475ff"})
            }
            if (protectedView) feed.push({label:qsTr("Presentation privacy"),title:qsTr("Shelf and personal activity hidden"),color:accent})
            else {
                const p=center.player
                if (p) feed.push({label:p.identity || qsTr("Media"),title:p.trackTitle || qsTr("Media"),playing:p.isPlaying,media:true,control:p.canTogglePlaying,color:"#ff5778"})
                for (const e of upcoming.rows.slice(0,2)) feed.push({label:qsTr("Up next  ·  %1").arg(e.time),title:e.label,color:accent})
            }
            return feed.length ? feed : [{label:qsTr("Up next"),title:qsTr("No upcoming reminders or events"),color:accent}]
        }
    }
    Behavior on detail { NumberAnimation { duration: center.duration(190); easing.type: Easing.OutCubic } }
    readonly property var audioNodes: audioPicker || (!lastActivity && detail>0) ? Pipewire.nodes.values.filter(n=>
        n && (!n.isStream || (n.isSink && !String(n.name).startsWith("omarchy_speaker_tuning"))) && !!n.audio) : []
    PwObjectTracker { objects: center.audioNodes }
    onAudioPickerChanged: {
        if (audioPicker) { lastActivity=false; mixer.forceActiveFocus() }
        else if (soundButton) soundButton.forceActiveFocus()
    }
    property Item soundButton: null
    CoveUi.SoundPage {
        id: mixer
        width: center.width; height: center.height
        x: Math.round((1-center.detail)*width)
        visible: !center.lastActivity && (center.detail>0 || center.audioPicker)
        enabled: center.audioPicker
        nodes: center.audioNodes; sink: center.sink; mic: center.mic
        ink: center.ink; accent: center.accent; catalog: center.catalog
        protectedView: center.protectedView
        onBack: center.audioPicker=false
        onSettings: center.openSettings(13)
        onSelectDevice: node=>{
            if (node && center.audioNodes.includes(node) && !node.isStream)
                center.apply([node.isSink ? "omarchy-audio-output-set-default" : "omarchy-audio-input-set-default",String(node.id),node.name])
        }
    }
    property var catalog: null
    function label(text) { return catalog ? catalog.t(text,text) : text }
    required property color ink
    required property bool quiet
    property var studio: ({})
    property bool audioPicker: false
    readonly property var connected: Bluetooth.devices.values.filter(d=>d.connected)
    readonly property string bluetoothNote: connected.map(d=>d.name+(d.batteryAvailable ? " "+Math.round(d.battery*100)+"%" : "")).join(", ")
    property real recordedAt: 0
    property int elapsed: 0
    Process {
        running: center.recording
        command: ["stat","-c","%Y",Quickshell.env("XDG_RUNTIME_DIR")+"/omarchy-screenrecord-pid"]
        stdout: StdioCollector { onStreamFinished: center.recordedAt=Number(text.trim())*1000 || Date.now() }
    }
    Timer {
        repeat: true; running: center.recording && center.recordedAt>0; interval: 1000; triggeredOnStart: true
        onTriggered: center.elapsed=Math.max(0,Math.floor((Date.now()-center.recordedAt)/1000))
    }
    property var placements: null
    readonly property var deviceKeys: ["wifi","bluetooth","displayIcon","soundIcon","battery"]
    signal closePanel()
    signal openSettings(int section)
    signal toggleFocus()
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var mic: Pipewire.defaultAudioSource
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.isPlaying) || players[0] || null
    readonly property color tileColor: Qt.alpha(ink,studio.contrast ? .23 : .105)
    readonly property var wireless: Networking.devices?.values.find(d=>d.type===DeviceType.Wifi && d.connected)
    readonly property var wifi: ({radio:Networking.wifiEnabled ? "on" : "off",connected:!!wireless,
        ssid:wireless?.networks?.values.find(n=>n.connected)?.name || qsTr("Connected")})
    property var night: ({})
    property int display: -1
    property int reminders: 0
    property var recorder: null
    property bool protectedView: false
    readonly property bool recording: recorder ? recorder.recording : recordStatus.detected
    onRecordingChanged: if (!recording) { recordedAt=0; elapsed=0 }
    Process {
        id: recordStatus
        command: ["omarchy-capture-screenrecording","--status"]
        property bool detected: false
        running: !center.recorder
        onExited: code=>detected=code===0
    }
    Process {
        command: ["omarchy-reminder","show","--json"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: center.reminders=Math.max(0,Number(center.read(text)?.count)||0)
        }
    }
    PwObjectTracker { objects: [center.sink,center.mic].filter(o=>!!o) }
    function launch(args) {
        closePanel()
        Quickshell.execDetached(args)
    }
    function read(text) { try { return JSON.parse(text) } catch (e) { return {} } }
    Process {
        id: nightStatus
        running: true
        command: ["omarchy-shell","nightlight","status"]
        stdout: StdioCollector { onStreamFinished: center.night = center.read(text) }
    }
    Process {
        id: brightness
        running: true
        command: ["omarchy-brightness-display"]
        stdout: StdioCollector {
            onStreamFinished: if (/^[0-9]{1,3}%?$/.test(text.trim())) center.display = parseInt(text)
        }
    }
    Process {
        id: change
        onExited: code=>{
            if (code!==0) center.problem=qsTr("Device unavailable. Check your connection.")
            if (command[0]==="omarchy-shell") nightStatus.running = true
        }
    }
    function apply(args) {
        if (change.running) return
        problem=""
        change.command = args
        change.running = true
    }
    component Tile: Rectangle {
        readonly property bool dark: center.ink.hslLightness>.5
        color: dark || center.studio.contrast ? center.tileColor : "#aaffffff"
        radius: 19
        border.color: Qt.alpha(center.ink,center.studio.contrast ? .4 : dark ? .10 : .075)
        Rectangle {
            anchors.fill: parent; anchors.margins: 1; radius: 18
            gradient: Gradient {
                GradientStop { position: 0; color: "#11ffffff" }
                GradientStop { position: 1; color: "#00ffffff" }
            }
        }
        width: center.width
    }
    component Control: AbstractButton {
        id: button
        required property string glyph
        property bool active: false
        property string note: ""
        property color tint: center.accent
        property bool link: false
        signal more()
        width: parent.width
        height: 55
        hoverEnabled: true
        opacity: enabled ? 1 : .65
        Accessible.name: text+(note ? "  "+note : "")
        scale: down ? .965 : 1
        Behavior on scale { NumberAnimation { duration: center.duration(115); easing.type: Easing.OutCubic } }
        background: Rectangle {
            radius: 17; color: Qt.alpha(center.ink,button.down ? .16 : button.hovered ? .085 : 0)
            border.color: button.visualFocus ? center.accent : "transparent"
            Behavior on color { ColorAnimation { duration: center.duration(105) } }
        }
        Rectangle {
            x: 9; y: (parent.height-height)/2
            width: 35; height: 35; radius: 18
            color: button.active ? button.tint : Qt.alpha(center.ink,0.15)
            Behavior on color { ColorAnimation { duration: center.duration(135) } }
            CoveUi.StatusGlyph {
                anchors.centerIn: parent; height: 21; width: 29
                symbol: button.glyph
                ink: button.active ? "white" : center.ink
            }
        }
        Column {
            x: 51
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width-x-(button.link ? 23 : 5)
            CoveUi.Ink { text: button.text; font.weight: Font.DemiBold; width: parent.width; color: center.ink }
            CoveUi.Ink { visible: !!text; text: button.note; font.pixelSize: 11; width: parent.width; color: Qt.alpha(center.ink,0.67) }
        }
        CoveUi.CoveButton {
            anchors.right: parent.right
            height: parent.height
            width: 24
            visible: button.link
            text: "›"
            ink: center.ink
            Accessible.name: button.text + qsTr(" details")
            onClicked: button.more()
        }
    }
    property bool editing: false
    property bool focusOptions: false
    property string problem: ""
    readonly property string home: Quickshell.env("HOME")
    FileView {
        id: orderFile; path: center.home+"/.local/state/omarchy/cove/modules.json"
        blockAllReads: true; blockWrites: true; printErrors: false
    }
    readonly property var order: {
        const ids=read(orderFile.text())
        return Array.isArray(ids) && ids.length===4 && [0,1,2,3].every(i=>ids.includes(i)) ? ids : [0,1,2,3]
    }
    function shift(index,delta) {
        const ids=order.slice()
        ids.splice(index+delta,0,ids.splice(index,1)[0])
        orderFile.setText(JSON.stringify(ids))
    }
    Flickable {
        width: center.width; height: center.height
        x: -Math.round(width*center.detail)
        enabled: !center.audioPicker && !center.activity
        visible: center.detail<1
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width; contentHeight: dashboard.implicitHeight
        interactive: contentHeight>height
        ScrollBar.vertical: ScrollBar { width: 5 }
        Column {
            id: dashboard
            width: center.width
            spacing: 9
    Row {
        width: center.width
        CoveUi.Ink { width: center.width-151; font.pixelSize: center.recording ? 13 : 16; font.letterSpacing: -.3; height: 28; color: center.ink; text: center.recording ? qsTr("Recording  %1:%2  ·  Mic %3").arg(Math.floor(center.elapsed/60)).arg(("0"+center.elapsed%60).slice(-2)).arg(center.mic?.audio && !center.mic.audio.muted ? "on" : "off") : center.protectedView ? center.label("Presentation privacy on") : center.label("Control Center"); font.weight: Font.DemiBold; leftPadding: 8 }
        CoveUi.CoveButton {
            id: activityButton
            width: 77; height: 28; radius: 14; fill: center.tileColor; ink: center.ink
            text: qsTr("Activity")
            onClicked: center.activity=true
        }
        Item { width: 6; height: 1 }
        CoveUi.CoveButton {
            width: 68; height: 28; radius: 14; fill: center.tileColor; ink: center.ink
            text: center.editing ? center.label("Done") : center.label("Edit")
            onClicked: { center.editing=!center.editing; center.audioPicker=false; center.focusOptions=false }
        }
    }
    Repeater {
        model: center.order
        Loader {
            required property int modelData
            required property int index
            width: center.width
            sourceComponent: center.editing ? arrange : [quick,light,volume,media][modelData]
            property int slot: index
            property int moduleId: modelData
        }
    }
    Component {
        id: arrange
        Tile {
            height: 42
            CoveUi.Ink {
                x: 14; height: parent.height; color: center.ink
                text: [qsTr("Quick Controls"),center.label("Display"),center.label("Sound"),qsTr("Now Playing")][parent.parent.moduleId]
            }
            Row {
                anchors.right: parent.right; anchors.rightMargin: 8; y: 7
                CoveUi.CoveButton { ink: center.ink; text: "↑"; enabled: parent.parent.parent.slot>0; onClicked: center.shift(parent.parent.parent.slot,-1) }
                CoveUi.CoveButton { ink: center.ink; text: "↓"; enabled: parent.parent.parent.slot<3; onClicked: center.shift(parent.parent.parent.slot,1) }
            }
        }
    }
    Tile {
        visible: center.editing && !!center.placements
        height: 193
        CoveUi.Ink { x: 14; height: 31; text: qsTr("Drag controls between rows"); color: center.ink }
        Repeater {
            model: [true,false]
            Rectangle {
                id: zone
                required property bool modelData
                x: 7; width: center.width-14; height: 74; y: modelData ? 32 : 112; radius: 14
                color: receiver.containsDrag ? "#493b98ff" : center.tileColor
                CoveUi.Ink { x: 10; height: 27; text: zone.modelData ? qsTr("Menu Bar") : qsTr("Control Center Only"); color: center.ink; font.pixelSize: 12 }
                DropArea {
                    id: receiver; anchors.fill: parent; keys: ["cove-control"]
                    onDropped: drop=>{
                        const k=drop.source.key
                        if (!center.deviceKeys.includes(k) || center.placements[k]===zone.modelData || persist.running) return
                        const updates={}
                        updates[k]=zone.modelData
                        updates[k+"Active"]=false
                        persist.command=["python3","-B",decodeURIComponent(Qt.resolvedUrl("cove.py").toString().replace(/^(file|qs):\/\//,"")),"apply",JSON.stringify(updates)]
                        persist.running=true
                    }
                }
                Row {
                    x: 9; y: 30; spacing: 9
                    Repeater {
                        model: center.deviceKeys.filter(k=>!!center.placements?.[k]===zone.modelData)
                        Item {
                            required property string modelData
                            width: 48; height: 36
                            Rectangle {
                                id: chip
                                readonly property string key: parent.modelData
                                width: 48; height: 36; radius: 12; color: "#1572e1"
                                Drag.keys: ["cove-control"]; Drag.hotSpot.x: 24; Drag.hotSpot.y: 18
                                CoveUi.StatusGlyph { anchors.centerIn: parent; width: 28; height: 20; ink: "white"; symbol: chip.key.replace("Icon","") }
                                MouseArea {
                                    anchors.fill: parent; drag.target: chip
                                    onPositionChanged: if (drag.active) chip.Drag.active=true
                                    onReleased: { if (chip.Drag.active) chip.Drag.drop(); chip.x=0; chip.y=0 }
                                    onCanceled: { chip.Drag.cancel(); chip.x=0; chip.y=0 }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    Process { id: persist; onExited: code=>{ if (code!==0) center.problem=qsTr("Could not save menu bar preferences") } }
    CoveUi.Ink { visible: !!center.problem; text: center.problem; color: center.ink }
    Row {
        visible: center.focusOptions; spacing: 6
        Repeater {
            model: [15,30,60,120]
            CoveUi.CoveButton {
                required property int modelData
                width: (center.width-18)/4; height: 31; radius: 14
                ink: center.ink; fill: center.tileColor; text: qsTr("%1 min").arg(modelData)
                onClicked: {
                    Quickshell.execDetached(["omarchy-shell","coveDesktop","focusFor",String(modelData)])
                    center.focusOptions=false
                }
            }
        }
    }
    Component {
        id: quick
    Row {
        spacing: 9
        Tile {
            width: (center.width-9)/2
            height: 165
            Column {
                width: parent.width
                Control {
                    text: qsTr("Wi-Fi"); glyph: "wifi"; link: true
                    active: center.wifi.radio === "on"
                    note: center.wifi.connected && !center.protectedView ? center.wifi.ssid : active ? center.label("On") : center.label("Off")
                    onClicked: center.apply(["omarchy-network-wifi","toggle","--json"])
                    onMore: center.openSettings(10)
                }
                Control {
                    text: qsTr("Bluetooth"); glyph: "bluetooth"; link: true
                    active: !!center.adapter?.enabled
                    enabled: !!center.adapter && !change.running
                    note: !center.adapter ? qsTr("Unavailable") : active ? (!center.protectedView && center.bluetoothNote) || center.label("On") : center.label("Off")
                    onClicked: center.apply(["omarchy-bluetooth-power","toggle"])
                    onMore: center.openSettings(11)
                }
                Control {
                    text: center.label("Microphone"); glyph: active ? "mic" : "micMuted"
                    active: !!center.mic?.audio && !center.mic.audio.muted
                    enabled: !!center.mic?.audio
                    note: !center.mic?.audio ? qsTr("Unavailable") : active ? center.label("On") : center.label("Muted")
                    onClicked: center.apply(["omarchy-audio-input-mute"])
                }
            }
        }
        Column {
            width: (center.width-9)/2
            spacing: 6
            Tile {
                width: parent.width; height: 51
                Control {
                    height: parent.height; text: center.label("Focus"); glyph: "moon"; tint: "#7255d4"
                    link: true; onMore: center.focusOptions=!center.focusOptions
                    active: center.quiet; note: active ? qsTr("Do Not Disturb") : center.label("Off")
                    onClicked: center.toggleFocus()
                }
            }
            Tile {
                width: parent.width; height: 51
                Control {
                    height: parent.height; text: center.label("Night Light"); glyph: "sun"; tint: "#ea9026"
                    active: !!center.night.enabled
                    onClicked: center.apply(["omarchy-shell","nightlight","toggle"])
                }
            }
            Tile {
                width: parent.width; height: 51
                Control {
                    height: parent.height; text: center.label("Screenshot"); glyph: "camera"
                    onClicked: center.launch(["omarchy-menu","summon","trigger.capture"])
                }
            }
        }
    }
    }
    component Level: Tile {
        id: level
        required property string label
        required property real fraction
        required property string symbol
        signal setLevel(real amount)
        signal details()
        height: 72
        AbstractButton {
            id: heading
            width: parent.width-8; height: 29; x: 4; y: 3
            hoverEnabled: true
            Accessible.name: level.symbol==="sound" ? center.label("Sound Settings") : level.label
            background: Rectangle { radius: 14; color: Qt.alpha(center.ink,heading.hovered || heading.visualFocus ? .09 : 0) }
            CoveUi.Ink { x: 10; height: parent.height; text: level.label; font.weight: Font.DemiBold; color: center.ink }
            CoveUi.Ink {
                anchors.right: parent.right; anchors.rightMargin: 12; height: parent.height
                color: Qt.alpha(center.ink,.78)
                text: level.fraction>=0 ? Math.round(slider.value*100) + "%   ›" : level.symbol==="sound" ? center.label("Mixer")+"   ›" : qsTr("Options  ›")
            }
            onClicked: { if (level.symbol==="sound") center.soundButton=heading; level.details() }
        }
        Slider {
            id: slider
            x: 13; y: 30; height: 34; width: parent.width-26
            enabled: level.fraction >= 0
            Accessible.name: level.label
            value: Math.max(0,Math.min(1,level.fraction))
            leftPadding: 1; rightPadding: 1
            background: Rectangle {
                height: 24; width: slider.width; y: 5; radius: 12
                color: "#44000000"
                Rectangle { height: parent.height; width: 24+(parent.width-24)*slider.visualPosition; color: "white"; radius: 12 }

            }
            handle: Rectangle {
                width: 23; height: 23; y: 5.5; x: 0.5+(slider.width-24)*slider.visualPosition
                radius: 12; color: "white"; border.color: "#38000000"
            }
            onMoved: level.setLevel(value)
            CoveUi.StatusGlyph {
                x: 1; y: 9; z: 5; width: 22; height: 16
                ink: "#484854"; symbol: level.symbol
                level: level.symbol==="sound" ? slider.value : 1
            }
        }
    }
    Timer {
        id: dim
        interval: 180
        // Brightness has an independent trailing commit, including when a
        // user dismisses the panel immediately after dragging the slider.
        function commit() {
            if (center.display>=0) Quickshell.execDetached(["omarchy-brightness-display","--no-osd",Math.max(1,center.display)+"%"])
        }
        onTriggered: commit()
        Component.onDestruction: if (running) commit()
    }
    Component { id: light
    Level {
        label: center.label("Display"); symbol: "sun"; fraction: center.display/100
        onSetLevel: amount => { center.display = Math.round(amount*100); dim.restart() }
        onDetails: center.openSettings(12)
    }
    }
    Component { id: volume
    Level {
        label: center.label("Sound"); symbol: "sound"
        fraction: center.sink?.audio ? (center.sink.audio.muted ? 0 : center.sink.audio.volume) : -1
        onSetLevel: amount => {
            if (!center.sink?.audio) return
            center.sink.audio.volume=amount
            if (amount>0) center.sink.audio.muted=false
        }
        onDetails: center.audioPicker=!center.audioPicker
    }
    }
    Component { id: media
    Tile {
        height: seek.visible ? 82 : 58
        Rectangle {
            x: 9; y: 9; width: 40; height: 40; radius: 11
            color: center.tileColor; visible: art.status!==Image.Ready
            CoveUi.StatusGlyph { anchors.centerIn: parent; symbol: "note"; ink: Qt.alpha(center.ink,.75) }
        }
        Image {
            id: art; x: 9; y: 9; width: 40; height: 40; sourceSize.width: 96
            source: !center.protectedView && String(center.player?.trackArtUrl || "").startsWith("file:///") ? center.player.trackArtUrl : ""
            asynchronous: true; fillMode: Image.PreserveAspectFit
        }
        Slider {
            id: seek
            visible: !center.protectedView && !!center.player?.positionSupported && center.player.length>0
            x: 13; y: 53; width: parent.width-26; height: 24
            enabled: !!center.player?.canSeek
            property real now: 0
            readonly property var currentTrack: center.player
            onCurrentTrackChanged: now=currentTrack?.position || 0
            to: Math.max(1,center.player?.length || 1); value: now
            Accessible.name: qsTr("Playback position")
            onMoved: if (enabled) center.player.position=value
            Timer {
                interval: 750; triggeredOnStart: true; repeat: true
                running: seek.visible && !seek.pressed && !!center.player?.isPlaying
                onTriggered: seek.now=center.player?.position || 0
            }
        }
        Column {
            x: 59; width: parent.width-x-124
            y: 29-height/2
            CoveUi.Ink { width: parent.width; text: center.protectedView ? qsTr("Media") : center.player?.trackTitle || center.label("Not Playing"); color: center.ink; font.weight: Font.DemiBold }
            CoveUi.Ink { width: parent.width; text: center.protectedView ? "" : center.player?.trackArtist || center.player?.identity || ""; visible: !!text; color: Qt.alpha(center.ink,0.65) }
        }
        Row {
            y: 29-height/2
            anchors.right: parent.right; anchors.rightMargin: 8
            spacing: 2
            component Transport: CoveUi.CoveButton {
                required property string symbol
                width: 34; height: 34; radius: 17
                fill: enabled && (symbol==="play" || symbol==="pause") ? center.tileColor : "transparent"
                CoveUi.StatusGlyph { anchors.centerIn: parent; symbol: parent.symbol; ink: center.ink }
            }
            Transport { symbol: "previous"; text: ""; Accessible.name: center.label("Previous"); enabled: !!center.player?.canGoPrevious; onClicked: center.player.previous() }
            Transport { symbol: center.player?.isPlaying ? "pause" : "play"; Accessible.name: center.label(center.player?.isPlaying ? "Pause" : "Play"); enabled: !!center.player?.canTogglePlaying; onClicked: center.player.togglePlaying() }
            Transport { symbol: "next"; Accessible.name: center.label("Next"); enabled: !!center.player?.canGoNext; onClicked: center.player.next() }
        }
    }
    }
    component ShortcutButton: AbstractButton {
        id: shortcut
        required property string symbol
        required property string label
        property color tint: center.ink
        property int count: 0
        width: Math.floor((center.width-5*actions.spacing)/6)
        height: width
        hoverEnabled: true
        Accessible.name: label
        scale: down ? .94 : hovered ? 1.035 : 1
        Behavior on scale { NumberAnimation { duration: center.duration(120); easing.type: Easing.OutCubic } }
        background: Rectangle {
            radius: width/2
            color: shortcut.hovered || shortcut.visualFocus ? Qt.alpha(center.ink,.21) : center.tileColor
            border.color: shortcut.visualFocus ? "#358dff" : Qt.alpha(center.ink,.08)
        }
        contentItem: Item {
            CoveUi.StatusGlyph {
                anchors.centerIn: parent
                width: 35; height: 25
                symbol: shortcut.symbol; ink: shortcut.tint
            }
        }
        Rectangle {
            visible: shortcut.count>0
            anchors.right: parent.right
            width: Math.max(17,number.implicitWidth+7); height: 17; radius: 9
            color: "#e43745"
            CoveUi.Ink {
                id: number
                anchors.centerIn: parent; color: "white"; font.pixelSize: 11; font.weight: Font.Bold
                text: shortcut.count>99 ? "99+" : String(shortcut.count)
            }
        }
        ToolTip.visible: hovered || visualFocus
        ToolTip.delay: 350
        ToolTip.text: label
    }
    Row {
        id: actions
        visible: !center.editing
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 10
        Repeater {
            model: {
                const tools=center.studio.tools || ["record","reminder","clipboard","energy","appearance","settings"]
                return center.recording && !tools.includes("record") ? ["record",...tools.slice(1)] : tools
            }
            ShortcutButton {
                required property string modelData
                symbol: modelData==="record" && center.recording ? "stop" : modelData
                label: ({record:qsTr("Record Screen"),stop:qsTr("Stop Recording"),reminder:qsTr("Reminders"),clipboard:qsTr("Clipboard History"),energy:qsTr("Energy"),appearance:qsTr("Appearance"),settings:center.label("System Settings"),wifi:"Wi-Fi",bluetooth:"Bluetooth",sound:center.label("Sound"),display:center.label("Display")})[symbol]
                count: symbol==="reminder" ? center.reminders : 0
                tint: modelData==="record" ? "#ff524c" : center.ink
                enabled: modelData!=="record" || !recordStatus.running
                onClicked: {
                    if (modelData==="record") center.launch(center.recording ? ["omarchy-capture-screenrecording","--stop-recording"] : ["omarchy-menu","summon","trigger.capture.screenrecord"])
                    else if (modelData==="reminder") center.launch(count ? ["omarchy-menu","summon","trigger.reminder"] : ["omarchy-reminder","-i"])
                    else if (modelData==="clipboard") center.launch(["omarchy-shell","shell","summon","omarchy.clipboard"])
                    else center.openSettings(({energy:15,appearance:0,settings:-1,wifi:10,bluetooth:11,sound:13,display:12})[modelData])
                }
            }
        }
    }
        }
    }
}
