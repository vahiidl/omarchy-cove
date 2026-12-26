pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic

// The parent owns PipeWire subscriptions. Only bind to the current node,
// never a persisted name or a position in the list.
FocusScope {
    id: page
    required property var nodes
    required property var sink
    required property var mic
    required property color ink
    required property color accent
    required property bool protectedView
    property var catalog: null
    signal back()
    signal settings()
    signal selectDevice(var node)
    function label(key) { return catalog ? catalog.t(key,key) : key }
    function playback(node) {
        return !!node?.isStream && !!node.isSink && !String(node.name || "").startsWith("omarchy_speaker_tuning")
    }
    function nameFor(node,index) {
        const generic=label(node?.isStream ? "App" : node?.isSink ? "Output" : "Input")+" "+(index+1)
        if (!node || protectedView) return generic
        const title=node.ready && node.isStream ? node.properties?.["application.name"] : ""
        return String(title || node.description || node.name || generic).slice(0,128)
    }
    readonly property var playable: nodes.filter(n=>playback(n) && !!n?.audio)
    readonly property var devices: nodes.filter(n=>n && !n.isStream && !!n.audio)
    readonly property color tint: Qt.alpha(ink,.095)
    Keys.onEscapePressed: back()
    CoveButton {
        id: previous
        objectName: "back"
        x: 2; y: 1; height: 30; radius: 15; width: 78
        text: page.label("‹  Back"); ink: page.ink; fill: page.tint
        focus: true
        onClicked: page.back()
    }
    Ink {
        anchors.horizontalCenter: parent.horizontalCenter
        height: 32; color: page.ink
        text: page.label("Sound"); font.pixelSize: 16; font.weight: Font.DemiBold
    }
    CoveButton {
        anchors.right: parent.right; anchors.rightMargin: 2; y: 1
        height: 30; width: 32; radius: 15; fill: page.tint
        Accessible.name: page.label("Sound Settings")
        StatusGlyph { anchors.centerIn: parent; symbol: "settings"; ink: page.ink }
        onClicked: page.settings()
    }
    component Heading: Ink {
        width: parent.width; height: 26; leftPadding: 10
        color: page.ink; font.weight: Font.DemiBold
    }
    component VolumeRow: Item {
        id: row
        required property var node
        required property string title
        required property string token
        readonly property var audio: node?.audio || null
        readonly property bool muted: !!audio?.muted
        width: parent.width; height: 62
        enabled: !!audio
        CoveButton {
            id: mute
            objectName: "mute-"+row.token
            x: 11; y: 13; width: 36; height: 36; radius: 18
            fill: row.muted ? page.tint : page.accent
            Accessible.name: page.label(row.muted ? "Unmute" : "Mute")+" "+row.title
            StatusGlyph {
                anchors.centerIn: parent; symbol: "sound"
                ink: row.muted ? page.ink : "white"
                level: row.muted ? 0 : Math.max(.05,streamSlider.value)
            }
            onClicked: if (row.audio) row.audio.muted=!row.audio.muted
        }
        Ink {
            objectName: "label-"+row.token
            x: 58; y: 9; width: row.width-x-65; height: 20
            text: row.title; color: page.ink; font.weight: Font.Medium
        }
        Ink {
            x: row.width-64; y: 9; width: 50; height: 20; horizontalAlignment: Text.AlignRight
            text: row.muted ? page.label("Muted") : Math.round((row.audio?.volume ?? 0)*100)+"%"
            font.pixelSize: 12; color: Qt.alpha(page.ink,.75)
        }
        Slider {
            id: streamSlider
            objectName: "level-"+row.token
            x: 58; y: 28; height: 26; width: row.width-x-15
            Accessible.name: row.title
            value: Math.max(0,Math.min(1,row.audio?.volume ?? 0))
            stepSize: .01
            leftPadding: 0; rightPadding: 0
            onMoved: if (row.audio) {
                row.audio.volume=value
                if (value>0 && row.muted) row.audio.muted=false
            }
            background: Rectangle {
                y: 10; width: streamSlider.width; height: 6; radius: 3
                color: Qt.alpha(page.ink,.16)
                Rectangle {
                    width: 7+streamSlider.visualPosition*(parent.width-14); height: parent.height; radius: 3
                    color: row.muted ? Qt.alpha(page.ink,.34) : page.accent
                }
            }
            handle: Rectangle {
                x: streamSlider.visualPosition*(streamSlider.width-width); y: 5
                width: 16; height: 16; radius: 8; color: "white"
                border.color: streamSlider.visualFocus ? page.accent : "#30000000"
                border.width: streamSlider.visualFocus ? 2 : 1
            }
        }
    }
    Flickable {
        id: scroller
        anchors.fill: parent; anchors.topMargin: 42
        clip: true; boundsBehavior: Flickable.StopAtBounds
        contentWidth: width; contentHeight: body.implicitHeight
        ScrollBar.vertical: ScrollBar { width: 6 }
        Column {
            id: body
            width: scroller.width
            spacing: 6
            Rectangle {
                visible: !!page.sink?.audio
                width: parent.width; height: 62; radius: 18; color: page.tint
                VolumeRow { node: page.sink; title: page.label("Output volume"); token: "master" }
            }
            Heading { text: page.label("Applications") }
            Rectangle {
                width: parent.width; height: Math.max(54,streams.implicitHeight); radius: 18; color: page.tint
                Ink {
                    anchors.centerIn: parent; width: parent.width-20; horizontalAlignment: Text.AlignHCenter
                    visible: !page.playable.length; text: page.label("No apps playing audio"); color: Qt.alpha(page.ink,.72)
                }
                Column {
                    id: streams
                    width: parent.width
                    Repeater {
                        model: page.playable
                        VolumeRow {
                            required property var modelData
                            required property int index
                            node: modelData; token: String(modelData?.id ?? index)
                            title: page.nameFor(node,index)
                        }
                    }
                }
            }
            Repeater {
                model: [true,false]
                Column {
                    id: group
                    required property bool modelData
                    readonly property var members: page.devices.filter(n=>n.isSink===modelData)
                    width: parent.width; spacing: 6
                    visible: members.length>0
                    Heading { text: page.label(group.modelData ? "Output" : "Input") }
                    Rectangle {
                        width: parent.width; height: devices.implicitHeight+8; radius: 18; color: page.tint
                        Column {
                            id: devices
                            x: 4; y: 4; width: parent.width-8
                            Repeater {
                                model: group.members
                                CoveButton {
                                    id: device
                                    required property int index
                                    required property var modelData
                                    readonly property bool selected: !!modelData && (modelData===page.sink || modelData===page.mic)
                                    objectName: "device-"+modelData?.id
                                    width: devices.width; height: 38; radius: 14
                                    fill: selected ? Qt.alpha(page.accent,.24) : "transparent"
                                    text: page.nameFor(modelData,index)
                                    Accessible.checked: selected
                                    contentItem: Ink {
                                        leftPadding: 10; rightPadding: 36; text: device.text; color: page.ink
                                        Ink { anchors.right: parent.right; width: 26; height: parent.height; text: device.selected ? "✓" : ""; color: page.ink }
                                    }
                                    onClicked: if (modelData && !selected) page.selectDevice(modelData)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
