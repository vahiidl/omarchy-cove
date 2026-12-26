pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "ui" as Ui

Item {
    id: widgets
    required property var modelData
    required property var host
    readonly property var studio: host.studio
    readonly property var source: host.dashboard
    readonly property var player: Mpris.players.values.find(p=>p.isPlaying) || Mpris.players.values[0]
    readonly property bool dark: host.prefs.appearance!==0
    readonly property color ink: dark ? "white" : "#182333"
    readonly property var cards: [
        ["calendar",studio.calendarWidget!==false,304],["clock",studio.clockWidget,110],
        ["media",studio.mediaWidget!==false && !!player,100],["weather",host.prefs.weatherWidget,87],
        ["agenda",studio.agenda,158],["battery",studio.batteryWidget,96],["resources",studio.resources,174]
    ].filter(r=>!!r[1])
    function location(name) {
        let x=22,y=24
        for (const card of cards) {
            if (y+card[2]>modelData.height-104) { x+=342; y=24 }
            if (card[0]===name) return [x,y,326,card[2]]
            y+=card[2]+12
        }
        return [22,24,326,156]
    }
    Variants {
        model: widgets.cards.map(r=>r[0])
        PanelWindow {
            id: panel
            required property string modelData
            screen: widgets.modelData
            readonly property string key: screen.name+"."+modelData
            readonly property var base: widgets.location(modelData)
            readonly property var frame: temporary || widgets.studio.positions?.[key] || base
            property var temporary: null
            function persist() { if (temporary) widgets.host.entry("positions",key,temporary) }
            readonly property var saved: widgets.studio.positions?.[key]
            onSavedChanged: if (temporary && (!saved || JSON.stringify(saved)===JSON.stringify(temporary))) temporary=null
            anchors { left: true; top: true }
            margins {
                left: Math.max(0,Math.min(panel.frame[0],panel.screen.width-panel.implicitWidth))
                top: Math.max(0,Math.min(panel.frame[1],panel.screen.height-panel.implicitHeight-106))
            }
            implicitWidth: Math.min(screen.width,Math.max(288,frame[2]))
            implicitHeight: Math.min(screen.height-100,Math.max(base[3],frame[3]))
            WlrLayershell.namespace: "cove-widgets"
            WlrLayershell.layer: WlrLayer.Bottom
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: 0
            color: "transparent"
            Rectangle {
                anchors.fill: parent; radius: 24
                border.color: widgets.studio.contrast ? widgets.ink : "#66ffffff"
                color: Qt.alpha(widgets.dark ? "#212836" : "#f6f8fc",widgets.studio.solid || widgets.studio.contrast || widgets.host.blurAvailable===false ? 1 : .4+.006*(widgets.studio.widgetGlass ?? 76))
                Loader {
                    anchors.fill: parent; anchors.margins: 12; anchors.topMargin: 20
                    sourceComponent: ({calendar:calendar,clock:clock,weather:weather,battery:power,media:media,resources:graphs,agenda:agenda})[panel.modelData]
                }
                component Grip: MouseArea {
                    property bool resize: false
                    property point start
                    property var initial
                    hoverEnabled: true; cursorShape: resize ? Qt.SizeFDiagCursor : Qt.OpenHandCursor
                    onPressed: event=>{
                        start=mapToGlobal(event.x,event.y)
                        initial=[panel.margins.left,panel.margins.top,panel.width,panel.height]
                    }
                    onPositionChanged: event=>{
                        if (!pressed) return
                        const pt=mapToGlobal(event.x,event.y)
                        const next=initial.slice(), i=resize ? 2 : 0
                        next[i]=Math.round(Math.max(0,Math.min(panel.screen.width,initial[i]+pt.x-start.x)))
                        next[i+1]=Math.round(Math.max(0,Math.min(panel.screen.height,initial[i+1]+pt.y-start.y)))
                        panel.temporary=next
                    }
                    onDoubleClicked: {
                        panel.temporary=null
                        widgets.host.entry("positions",panel.key,null)
                    }
                    onReleased: panel.persist()
                    onCanceled: panel.temporary=null
                }
                Grip {
                    width: parent.width-34; x: 17; height: 20
                    Rectangle { anchors.centerIn: parent; width: 32; height: 4; radius: 2; color: Qt.alpha(widgets.ink,parent.containsMouse ? .65 : .2) }
                }
                Grip {
                    resize: true; width: 24; height: width; anchors.right: parent.right; anchors.bottom: parent.bottom
                    Rectangle { anchors.centerIn: parent; rotation: -45; width: 12; height: 3; radius: 2; color: Qt.alpha(widgets.ink,parent.containsMouse ? .65 : .2) }
                }
            }
        }
    }
    Component { id: calendar; Ui.CalendarCard { ink: widgets.ink } }
    Component {
        id: clock
        Ui.Ink {
            SystemClock { id: time; precision: SystemClock.Minutes }
            color: widgets.ink; horizontalAlignment: Text.AlignHCenter; font.pixelSize: Math.min(60,height*.7); font.weight: Font.Medium
            text: Qt.formatTime(time.date,widgets.host.prefs.time24 ? "HH:mm" : "h:mm AP")
        }
    }
    Component {
        id: weather
        Ui.Ink { color: widgets.ink; font.weight: Font.DemiBold; wrapMode: Text.Wrap; text: widgets.source?.forecast || "" }
    }
    Component {
        id: power
        Column {
            spacing: 9
            readonly property var battery: UPower.displayDevice
            Ui.Ink { color: widgets.ink; font.weight: Font.DemiBold; text: parent.battery?.isPresent ? qsTr("Battery   %1%").arg(Math.round(parent.battery.percentage*100)) : qsTr("External power") }
            Rectangle {
                width: parent.width-18; height: 12; radius: 6; color: Qt.alpha(widgets.ink,.17)
                Rectangle { height: parent.height; radius: 6; width: parent.width*(UPower.displayDevice?.percentage || 0); color: "#44cb71" }
            }
        }
    }
    Component {
        id: media
        Row {
            spacing: 9
            Column {
                width: parent.width-56; spacing: 4
                Ui.Ink { width: parent.width; color: widgets.ink; text: widgets.player?.trackTitle || qsTr("Now Playing"); font.weight: Font.Bold }
                Ui.Ink { width: parent.width; color: widgets.ink; opacity: .8; text: widgets.player?.trackArtist || widgets.player?.identity || "" }
            }
            Ui.CoveButton {
                width: 42; height: 42; radius: 21
                text: widgets.player?.isPlaying ? "Ⅱ" : "▶"; ink: widgets.ink; fill: Qt.alpha(ink,.12)
                enabled: !!widgets.player?.canTogglePlaying
                onClicked: widgets.player.togglePlaying()
            }
        }
    }
    Component {
        id: agenda
        Column {
            spacing: 6
            Ui.CoveButton {
                text: qsTr("Up Next    +"); ink: widgets.ink; fill: Qt.alpha(ink,.12)
                onClicked: Quickshell.execDetached(["omarchy-reminder","-i"])
            }
            Repeater {
                model: widgets.source?.agenda?.slice(0,4) || []
                Ui.Ink { required property var modelData; width: parent.width; color: widgets.ink; text: modelData.time+"   "+modelData.label }
            }
            Ui.Ink { visible: !widgets.source?.agenda?.length; color: widgets.ink; text: qsTr("No upcoming reminders or events") }
        }
    }
    Component {
        id: graphs
        Column {
            spacing: 8
            Repeater {
                model: ["cpu","memory","network"]
                Item {
                    id: chart
                    required property string modelData
                    required property int index
                    width: parent.width; height: 38
                    readonly property var points: widgets.source?.[modelData] || []
                    readonly property real peak: Math.max(1,...points)
                    readonly property real last: points[points.length-1] || 0
                    Ui.Ink { color: widgets.ink; text: ["CPU","RAM","Network"][chart.index]+"   "+(chart.index===2 ? chart.last.toFixed(1)+" MiB/s" : Math.round(chart.last*100)+"%") }
                    Row {
                        y: 18; height: 20; width: parent.width; spacing: 1
                        Repeater {
                            model: 40
                            Rectangle {
                                required property int index
                                width: parent.width/40-1; height: Math.max(2,20*(chart.points[index+chart.points.length-40] || 0)/chart.peak)
                                y: 20-height; radius: 2; color: ["#50afff","#47ca89","#fe9d58"][chart.index]
                            }
                        }
                    }
                }
            }
        }
    }
}
