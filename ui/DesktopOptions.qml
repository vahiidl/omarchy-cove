pragma ComponentBehavior: Bound
import QtQuick

Column {
    id: options
    required property Preferences prefs
    required property int section
    spacing: 12
    component Group: Rectangle {
        default property alias entries: rows.data
        width: parent.width
        height: rows.height
        color: options.prefs.group
        radius: 12
        Column { id: rows; width: parent.width }
    }
    component Heading: Ink { x: 10; height: 24; verticalAlignment: Text.AlignBottom; font.weight: Font.DemiBold }
    Loader {
        width: parent.width
        sourceComponent: options.section===1 ? dockPage : options.section===2 ? menuPage :
                         options.section===3 ? (options.prefs.libraryPage || builtIn) : null
    }
    Component {
        id: dockPage
        Column {
            spacing: 12
            Heading { text: qsTr("Dock") }
            Group {
                Row {
                    Repeater {
                        model: [qsTr("Size"), qsTr("Magnification")]
                        Item {
                            required property string modelData
                            required property int index
                            width: options.width / 2
                            height: 68
                            Ink { x: 10; y: 8; text: parent.modelData }
                            Adjust {
                                objectName: parent.index ? "magnification" : "dockSize"
                                Accessible.name: parent.modelData
                                x: 10
                                y: 23
                                width: parent.width - 20
                                prefs: options.prefs
                                value: prefs[objectName]
                                onMoved: prefs[objectName] = value
                            }
                            Ink { x: 10; y: 45; text: parent.index ? qsTr("Off") : qsTr("Small"); font.pixelSize: 10 }
                            Ink { anchors.right: parent.right; anchors.rightMargin: 10; y: 45; text: qsTr("Large"); font.pixelSize: 10 }
                        }
                    }
                }
            }
            Group {
                Setting {
                    prefs: options.prefs
                    key: "dockPosition"
                    title: qsTr("Dock position on screen")
                    choices: [qsTr("Bottom"), qsTr("Left"), qsTr("Right")]
                }
                Setting { prefs: options.prefs; key: "hideDock"; title: qsTr("Automatically hide and show the Dock") }
                Setting { visible: prefs.live; prefs: options.prefs; key: "dockScope"; title: qsTr("Open windows"); detail: prefs.separatePins ? qsTr("Workspace pins are independent") : qsTr("Pinned apps stay on every desktop"); choices: [qsTr("Current Workspace"), qsTr("All Workspaces")] }
                Setting { visible: prefs.live; prefs: options.prefs; key: "separatePins"; title: qsTr("Customize pins per workspace"); detail: qsTr("Starts with the shared pins until you edit this Dock") }
                Setting { visible: prefs.live; prefs: options.prefs; key: "dockBadges"; title: qsTr("Show notification badges") }
                Setting { visible: prefs.live; prefs: options.prefs; key: "dockDownloads"; title: qsTr("Show Downloads in Dock") }
                Setting { visible: prefs.live; prefs: options.prefs; key: "dockTrash"; title: qsTr("Show Trash in Dock") }
                Setting { visible: prefs.live && prefs.dockDownloads; prefs: options.prefs; key: "downloadsView"; title: qsTr("Downloads stack"); choices: [qsTr("Grid"), qsTr("Fan")] }
                Setting { prefs: options.prefs; key: "indicators"; title: qsTr("Show indicators for open applications"); last: true }
            }
            Heading { text: qsTr("Mission Control") }
            Group {
                visible: options.prefs.live
                Setting { prefs: options.prefs; key: "wallpaperClick"; title: qsTr("Click wallpaper to reveal the desktop") }
                Setting { prefs: options.prefs; key: "windowPreviews"; title: qsTr("Show window previews across Cove") }
                Setting { prefs: options.prefs; key: "overviewGesture"; title: qsTr("Swipe up with four fingers"); detail: qsTr("Enable only if this gesture is free"); last: true }
            }
            Group {
                visible: !options.prefs.live
                Setting {
                    prefs: options.prefs
                    key: "followWindow"
                    title: qsTr("Switch to a Space with open windows")
                    detail: qsTr("When switching to an application")
                    last: true
                }
            }
        }
    }
    Component {
        id: menuPage
        Column {
            spacing: 12
            Group {
                Setting {
                    visible: options.prefs.live
                    prefs: options.prefs
                    key: "barStyle"
                    title: qsTr("Menu bar background")
                    detail: options.prefs.extra.blur===false ? qsTr("Background blur is off in Appearance") :
                            options.prefs.barStyle===0 ? qsTr("Select Frosted to blur the bar") : options.prefs.barStyle===1 ? qsTr("Uses Hyprland background blur") : qsTr("Solid bar")
                    choices: [qsTr("Transparent"),qsTr("Frosted"),qsTr("Opaque")]
                    last: true
                }
                Setting { visible: !options.prefs.live; prefs: options.prefs; key: "barBackground"; title: qsTr("Show menu bar background"); last: true }
            }
            Loader {
                width: parent.width
                active: options.prefs.live
                visible: active
                sourceComponent: MenuEditor { prefs: options.prefs }
            }
            Heading { text: qsTr("Clock") }
            Group {
                Setting { visible: !options.prefs.live; prefs: options.prefs; key: "clock"; title: qsTr("Show clock"); symbol: "clock"; tileColor: "#8e8e93" }
                Setting { prefs: options.prefs; key: "dateVisible"; enabled: prefs.clock; opacity: enabled ? 1 : 0.45; title: qsTr("Show day and date") }
                Setting { prefs: options.prefs; key: "time24"; enabled: prefs.clock; opacity: enabled ? 1 : 0.45; title: qsTr("Use a 24-hour clock") }
                Setting { prefs: options.prefs; key: "seconds"; enabled: prefs.clock; opacity: enabled ? 1 : 0.45; title: qsTr("Show seconds"); last: true }
            }
            Heading { text: qsTr("Menu Bar Controls") }
            Group {
                Setting {
                    visible: options.prefs.live
                    prefs: options.prefs; key: "compactStatus"; title: qsTr("Use Cove status icons")
                    detail: qsTr("Turn off to restore the original widgets")
                    symbol: "controls"; tileColor: "#8e8e93"
                }
                Setting {
                    visible: prefs.compactStatus && prefs.menuWidgets.some(k=>k.startsWith("w:harshith.system-monitor:"))
                    prefs: options.prefs; key: "nativeMonitor"; studioFlag: true
                    title: qsTr("Use the original System Monitor")
                    detail: qsTr("Keep its dashboard and display modes")
                }
                Setting {
                    visible: prefs.compactStatus && prefs.menuWidgets.some(k=>k.startsWith("w:omarchy.keyboard-layout:"))
                    prefs: options.prefs; key: "plainInput"; studioFlag: true
                    title: qsTr("Show language without a badge")
                }
                Setting { visible: !prefs.live; prefs: options.prefs; key: "settingsIcon"; title: qsTr("System Settings"); symbol: "settings"; tileColor: "#8e8e93" }
                Repeater {
                    model: [["wifi","Wi-Fi & Ethernet","wifi"],["bluetooth","Bluetooth","bluetooth"],["battery","Battery","battery"],
                            ["displayIcon","Display","display"],["soundIcon","Sound","sound"]]
                    Setting {
                        required property var modelData
                        prefs: options.prefs
                        readonly property bool conditional: prefs.live && prefs.compactStatus
                        visible: conditional ? !!prefs[modelData[0]] : modelData[0]!=="battery" || prefs.compactStatus
                        key: modelData[0]+(conditional ? "Active" : "")
                        title: conditional ? qsTr("Show %1 only when active").arg(modelData[1]) : modelData[1]
                        symbol: modelData[2]
                        tileColor: symbol==="battery" ? "#34bc59" : symbol==="sound" ? "#fc4153" : "#1685f8"
                    }
                }
                Setting { visible: prefs.compactStatus && (prefs.battery || !prefs.live); enabled: prefs.battery; opacity: enabled ? 1 : .45; prefs: options.prefs; key: "percentage"; title: qsTr("Show battery percentage"); last: true }
            }
        }
    }
    Component { id: builtIn; WallpaperChoices { prefs: options.prefs } }
}
