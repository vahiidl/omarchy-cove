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
    Heading { visible: options.section === 1; text: qsTr("Dock") }
    Group {
        visible: options.section === 1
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
        visible: options.section === 1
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
    Heading { visible: options.section === 1; text: qsTr("Mission Control") }
    Group {
        visible: options.section === 1 && options.prefs.live
        Setting { prefs: options.prefs; key: "wallpaperClick"; title: qsTr("Click wallpaper to reveal the desktop") }
        Setting { prefs: options.prefs; key: "windowPreviews"; title: qsTr("Show window previews across Cove") }
        Setting { prefs: options.prefs; key: "hotCorner"; title: qsTr("Open from the top-left corner") }
        Setting { prefs: options.prefs; key: "overviewGesture"; title: qsTr("Swipe up with four fingers"); detail: qsTr("Enable only if this gesture is free") }
        Setting { prefs: options.prefs; key: "desktopWidgets"; title: qsTr("Desktop calendar and Now Playing") }
        Setting { visible: prefs.desktopWidgets; prefs: options.prefs; key: "weatherWidget"; title: qsTr("Weather widget"); detail: qsTr("Checks wttr.in every 30 minutes via Omarchy"); last: true }
    }
    Group {
        visible: options.section === 1 && !options.prefs.live
        Setting {
            prefs: options.prefs
            key: "followWindow"
            title: qsTr("Switch to a Space with open windows")
            detail: qsTr("When switching to an application")
            last: true
        }
    }
    Group {
        visible: options.section === 2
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
        active: options.section===2 && options.prefs.live
        visible: active
        sourceComponent: MenuEditor { prefs: options.prefs }
    }
    Heading { visible: options.section === 2; text: qsTr("Clock") }
    Group {
        visible: options.section === 2
        Setting { prefs: options.prefs; key: "clock"; title: qsTr("Show clock"); symbol: "clock"; tileColor: "#8e8e93" }
        Setting { prefs: options.prefs; key: "dateVisible"; enabled: prefs.clock; opacity: enabled ? 1 : 0.45; title: qsTr("Show day and date") }
        Setting { prefs: options.prefs; key: "time24"; enabled: prefs.clock; opacity: enabled ? 1 : 0.45; title: qsTr("Use a 24-hour clock") }
        Setting { prefs: options.prefs; key: "seconds"; enabled: prefs.clock; opacity: enabled ? 1 : 0.45; title: qsTr("Show seconds"); last: true }
    }
    Heading { visible: options.section === 2; text: qsTr("Menu Bar Controls") }
    Group {
        visible: options.section === 2
        Setting {
            visible: options.prefs.live
            prefs: options.prefs; key: "compactStatus"; title: qsTr("Use Cove status icons")
            detail: qsTr("Turn off to use Omarchy device panels")
            symbol: "controls"; tileColor: "#8e8e93"
        }
        Setting { prefs: options.prefs; key: "settingsIcon"; title: qsTr("System Settings"); symbol: "settings"; tileColor: "#8e8e93" }
        Setting { prefs: options.prefs; key: "wifi"; placement: prefs.live && prefs.compactStatus; title: qsTr("Wi-Fi & Ethernet"); symbol: "wifi" }
        Setting { prefs: options.prefs; key: "bluetooth"; placement: prefs.live && prefs.compactStatus; title: qsTr("Bluetooth"); symbol: "bluetooth" }
        Setting { visible: prefs.compactStatus; prefs: options.prefs; key: "battery"; placement: prefs.live && prefs.compactStatus; title: qsTr("Battery"); symbol: "battery"; tileColor: "#34bc59" }
        Setting { visible: prefs.compactStatus; prefs: options.prefs; key: "percentage"; enabled: prefs.battery; opacity: enabled ? 1 : 0.45; title: qsTr("Show battery percentage") }
        Setting { prefs: options.prefs; key: "displayIcon"; placement: prefs.live && prefs.compactStatus; title: qsTr("Display"); symbol: "display" }
        Setting { prefs: options.prefs; key: "soundIcon"; placement: prefs.live && prefs.compactStatus; title: qsTr("Sound"); symbol: "sound"; tileColor: "#fc4153"; last: true }
    }
    Loader {
        width: parent.width
        active: options.section === 3
        visible: active
        sourceComponent: options.prefs.libraryPage || builtIn
    }
    Component { id: builtIn; WallpaperChoices { prefs: options.prefs } }
}
