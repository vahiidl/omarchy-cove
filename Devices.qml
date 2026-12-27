pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Quickshell.Io
import "ui/Backend.js" as Backend
import "ui" as CoveUi
import "ui/Hubs.js" as Hubs

Column {
    id: page
    required property int section
    required property CoveUi.Preferences prefs
    property bool pendingChanges: false
    signal profile(string action, var options)
    spacing: 12

    signal navigate(int route)
    readonly property int owner: Hubs.owner(section)
    readonly property bool writing: !!controls.item?.writing || !!network.item?.writing || !!detailPane.item?.writing
    function linkFor(route) {
        for (let i=0;i<groups.count;i++) {
            const link=groups.itemAt(i)?.linkFor(route)
            if (link) return link
        }
        return null
    }

    Loader {
        id: controls
        width: page.width
        active: (page.section>=9 && page.section<=15) || page.section===29
        visible: active && height>0
        sourceComponent: DeviceControls { prefs: page.prefs; section: page.section }
    }
    Loader {
        id: network
        width: page.width
        active: page.section===29
        visible: active
        sourceComponent: SystemHub { prefs: page.prefs; section: 29; pending: page.pendingChanges }
    }

    // Only the machine summary and read-only hardware pane survive a return.
    // They describe this machine for the lifetime of the Settings window.
    component MachinePage: Loader {
        required property int destination
        property bool retained: false
        width: page.width
        readonly property bool current: page.section===destination
        visible: current
        active: current || retained
        onCurrentChanged: if (current) retained=true
    }
    MachinePage {
        destination: 7
        sourceComponent: Rectangle {
            id: computer
            implicitHeight: 116; radius: 12; color: page.prefs.group
            property var info: []
            Process {
                command: Backend.read(decodeURIComponent(Qt.resolvedUrl("settings_data.py").toString().replace(/^(file|qs):\/\//,"")),"7")
                running: true
                stdout: StdioCollector {
                    onStreamFinished: {
                        try { computer.info=JSON.parse(text).computer || [] }
                        catch (e) { computer.info=[] }
                    }
                }
            }
            Rectangle {
                x: 21; y: 20; width: 114; height: 72; radius: 6
                color: "#222226"
                Image {
                    anchors.fill: parent; anchors.margins: 3
                    source: page.prefs.preview
                    sourceSize.width: 228; asynchronous: true
                    fillMode: Image.PreserveAspectCrop; clip: true
                }
                Rectangle { width: 132; height: 5; x: -9; y: 72; radius: 3; color: "#a6a6af" }
            }
            Column {
                x: 163; width: parent.width-x-14; spacing: 4; anchors.verticalCenter: parent.verticalCenter
                CoveUi.Ink { width: parent.width; text: computer.info[1]?.value || "Omarchy"; font.weight: Font.DemiBold; font.pixelSize: 17 }
                CoveUi.Ink { width: parent.width; text: computer.info[3]?.value || ""; color: page.prefs.muted }
                CoveUi.Ink { width: parent.width; text: computer.info.length ? qsTr("%1 memory").arg(computer.info[4].value) : ""; color: page.prefs.muted }
            }
        }
    }

    Repeater {
        id: groups
        model: Hubs.details[page.owner] || []
        Column {
            id: group
            visible: page.section===page.owner
            required property var modelData
            width: page.width
            function linkFor(route) { return links.itemAt(modelData.indexOf(route)) }
            Repeater {
                id: links
                model: group.modelData
                CoveUi.CoveButton {
                    id: link
                    required property int index
                    required property int modelData
                    readonly property var meta: Hubs.meta(modelData)
                    objectName: "detail"+modelData
                    width: group.width; height: 45
                    Accessible.name: meta[1]
                    onClicked: page.navigate(modelData)
                    background: Rectangle {
                        color: link.hovered ? Qt.tint(page.prefs.group,"#10888888") : page.prefs.group
                        topLeftRadius: link.index===0 ? 12 : 0; topRightRadius: topLeftRadius
                        bottomLeftRadius: link.index===group.modelData.length-1 ? 12 : 0; bottomRightRadius: bottomLeftRadius
                        Rectangle { visible: link.index>0; x: 45; width: parent.width-57; height: 1; color: page.prefs.line }
                    }
                    contentItem: Item {
                        Rectangle {
                            x: 12; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; radius: 6
                            color: link.meta[3]
                            CoveUi.Ink {
                                anchors.centerIn: parent
                                text: link.meta[2]; font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 13; color: "white"
                            }
                        }
                        CoveUi.Ink {
                            x: 45; height: parent.height; width: parent.width-79
                            text: link.meta[1]; color: page.prefs.ink
                        }
                        CoveUi.Chevron {
                            anchors.rightMargin: 8; rotation: -90
                            ink: page.prefs.muted; opacity: link.hovered ? 1 : .72
                        }
                    }
                }
            }
        }
    }

    MachinePage {
        destination: 26
        objectName: "detailBody26"
        sourceComponent: SystemHub { prefs: page.prefs; section: 26; pending: page.pendingChanges }
    }

    // Dynamic data and editors belong only to the current page.
    Loader {
        id: detailPane
        objectName: active ? "detailBody"+page.section : ""
        width: page.width
        visible: active
        active: page.section!==26 && page.section!==page.owner
        readonly property int tab: page.section===37 ? 8 : page.section===56 ? 7 :
            page.section>=46 && page.section<=52 ? page.section-46 : -1
        sourceComponent: page.section===53 ? profilePane : tab>=0 ? customPane : nativePane
    }
    Component {
        id: customPane
        Studio {
            prefs: page.prefs; tab: detailPane.tab; pending: page.pendingChanges
            onRequest: (action,options)=>page.profile(action,options)
        }
    }
    Component {
        id: nativePane
        SystemHub {
            prefs: page.prefs
            section: page.section===54 ? 33 : page.section===55 ? 39 : page.section
            pending: page.pendingChanges
        }
    }
    Component {
        id: profilePane
        Column {
            id: profiles
            spacing: 0
            CoveUi.Ink {
                width: profiles.width; wrapMode: Text.Wrap; bottomPadding: 8
                text: page.pendingChanges ? qsTr("Apply or revert changes first.") :
                    qsTr("Load immediately switches appearance, wallpaper, shared Dock pins, window layout and Focus.")
                color: page.prefs.muted
            }
            Repeater {
                model: ["Work","Personal","Presentation"]
                Rectangle {
                    id: profile
                    required property string modelData
                    required property int index
                    width: profiles.width; height: 45; color: page.prefs.group
                    topLeftRadius: index===0 ? 12 : 0; topRightRadius: topLeftRadius
                    bottomLeftRadius: index===2 ? 12 : 0; bottomRightRadius: bottomLeftRadius
                    Rectangle { x: 12; width: parent.width-24; height: 1; visible: profile.index>0; color: page.prefs.line }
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
                            text: qsTr("Load"); visible: profile.saved
                            fill: page.prefs.accent; ink: page.prefs.accentText
                            onClicked: page.profile("profile-load",{slot:profile.modelData})
                        }
                    }
                }
            }
            CoveUi.Ink { font.weight: Font.DemiBold; visible: page.prefs.recent.length>0; text: qsTr("Recent Cove Changes") }
            Repeater {
                model: page.prefs.recent
                Row {
                    id: historyRow
                    required property var modelData
                    width: profiles.width; spacing: 6
                    CoveUi.Ink { width: profiles.width*.35; height: 36; text: historyRow.modelData.at.slice(0,16).replace("T"," ") }
                    CoveUi.Picker {
                        prefs: page.prefs
                        id: field
                        width: profiles.width*.4; height: 36
                        model: [qsTr("All changes")].concat(historyRow.modelData.keys)
                    }
                    CoveUi.CoveButton {
                        text: qsTr("Undo"); fill: page.prefs.group; height: 36; enabled: !page.pendingChanges
                        onClicked: page.profile("history-load",{at:historyRow.modelData.at,key:field.currentIndex ? field.currentText : ""})
                    }
                }
            }
        }
    }
}
