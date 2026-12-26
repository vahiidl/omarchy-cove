pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import "Clock.js" as Clock

FocusScope {
    id: desktop
    signal exitRequested()
    property alias motion: prefs.motion
    property alias preferences: prefs
    readonly property Spaces spaces: prefs.spaces
    property bool opened: true
    property bool minimized: false
    property bool zoomed: false
    property var history: [0]
    property int cursor: 0
    readonly property int section: history[cursor] ?? 0
    readonly property var sections: [qsTr("Appearance"), qsTr("Desktop & Dock"), qsTr("Menu Bar"),
        qsTr("Wallpaper"), qsTr("Mouse"), qsTr("Trackpad")]
    property real dx: 0
    property real dy: 0
    readonly property bool vertical: prefs.dockPosition !== 0
    readonly property int edge: vertical || prefs.hideDock ? 10 : dock.height + 12
    focus: true
    clip: true
    palette.windowText: prefs.ink
    palette.text: prefs.ink
    palette.buttonText: prefs.ink
    palette.window: prefs.panel
    palette.base: prefs.panel
    palette.button: prefs.group
    palette.highlight: prefs.accent
    palette.highlightedText: prefs.accentText

    Preferences { id: prefs }
    function visit(index) {
        if (section !== index) {
            history = history.slice(0, cursor + 1).concat(index).slice(-48)
            cursor = history.length - 1
        }
        if (opened && prefs.followWindow) spaces.select(spaces.windowSpace)
        else spaces.windowSpace = spaces.current
        opened = true
        minimized = false
    }
    function step(direction) {
        cursor = Math.max(0, Math.min(history.length - 1, cursor + direction))
    }
    Item {
        id: workspace
        anchors.fill: parent
        enabled: !desktop.spaces.overview
        // The menu and Dock stay fixed while adjacent desktops slide past them.
        property real remaining: 0
        property int previous: -1
        property int direction: 1
        readonly property real incoming: remaining * direction * width
        readonly property real outgoing: incoming - direction * width
        readonly property bool leaving: slide.running && previous === desktop.spaces.windowSpace
        readonly property real windowOffset: leaving ? outgoing : incoming
        Connections {
            target: desktop.spaces
            function onSwitching(previous, destination) {
                if (!desktop.motion) return
                workspace.previous = previous
                workspace.direction = destination > previous ? 1 : -1
                slide.restart()
            }
            function onOverviewChanged() {
                slide.stop()
                workspace.remaining = 0
            }
        }
        NumberAnimation {
            id: slide
            target: workspace
            property: "remaining"
            from: 1
            to: 0
            duration: desktop.motion
            easing.type: Easing.OutCubic
        }
        Image {
            width: parent.width
            height: parent.height
            x: workspace.outgoing
            visible: slide.running
            source: visible ? "../assets/" + prefs.pictures[desktop.spaces.backgrounds[workspace.previous]] + ".png" : ""
            fillMode: Image.PreserveAspectCrop
        }
        Image {
            width: parent.width
            height: parent.height
            x: workspace.incoming
            source: prefs.image
            fillMode: Image.PreserveAspectCrop
        }
        Rectangle {
            anchors.fill: parent
            color: prefs.dark && prefs.wallpaper < 3 ? "#46051a35" : "transparent"
        }
        MouseArea { anchors.fill: parent; onClicked: desktop.minimized = desktop.opened }
        Rectangle {
            id: bar
            width: parent.width
            height: 30
            color: prefs.barBackground ? Qt.alpha(prefs.panel, 0.88) : "transparent"
            property color foreground: prefs.barBackground ? prefs.ink : "white"
            component MenuItem: CoveButton {
                id: menuButton
                height: 30
                ink: bar.foreground
                contentItem: Ink {
                    color: bar.foreground
                    text: menuButton.text
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignHCenter
                    style: prefs.barBackground ? Text.Normal : Text.Raised
                    styleColor: "#62000000"
                }
            }
            Row {
                id: previewMenu
                x: 8
                MenuItem { text: "Cove"; objectName: "restore"; onClicked: desktop.visit(desktop.section) }
                MenuItem {
                    text: settings.visible ? qsTr("Show Desktop") : qsTr("System Settings")
                    objectName: "showDesktop"
                    onClicked: {
                        if (settings.visible) desktop.minimized = true
                        else desktop.visit(desktop.section)
                    }
                }
                MenuItem {
                    text: qsTr("Mission Control")
                    objectName: "mission"
                    onClicked: desktop.spaces.overview = true
                }
                MenuItem { objectName: "exit"; text: qsTr("Exit Preview"); onClicked: desktop.exitRequested() }
            }
            Row {
                anchors.right: parent.right
                anchors.rightMargin: 10
                visible: desktop.width > previewMenu.width + width + 24
                component Mark: CoveButton {
                    id: mark
                    required property string symbol
                    objectName: symbol+"Status"
                    width: 36; height: 30
                    onClicked: desktop.visit(2)
                    contentItem: Item {
                        StatusGlyph {
                            anchors.centerIn: parent
                            symbol: mark.symbol
                            ink: bar.foreground
                            level: mark.symbol === "battery" ? 0.82 : 1
                            charging: mark.symbol === "battery"
                        }
                    }
                }
                Mark { visible: prefs.settingsIcon; symbol: "settings"; Accessible.name: qsTr("System Settings"); onClicked: desktop.visit(0) }
                Mark { visible: prefs.bluetooth; symbol: "bluetooth"; Accessible.name: qsTr("Bluetooth") }
                Mark { visible: prefs.displayIcon; symbol: "display"; Accessible.name: qsTr("Display") }
                Mark { visible: prefs.soundIcon; symbol: "sound"; Accessible.name: qsTr("Sound") }
                Ink { visible: prefs.battery && prefs.percentage; height: 30; text: "82%"; color: bar.foreground }
                Mark { visible: prefs.battery; symbol: "battery"; width: 42; Accessible.name: qsTr("Sample battery") }
                Mark { visible: prefs.wifi; symbol: "wifi"; Accessible.name: qsTr("Wi-Fi") }
                Mark { symbol: "controls"; Accessible.name: qsTr("Menu Bar Controls") }
                MenuItem {
                    objectName: "clockStatus"
                    visible: prefs.clock
                    text: Clock.format(new Date(2026,8,9,20,11,24), Qt.locale("en_US"), prefs.dateVisible, prefs.time24, prefs.seconds)
                    onClicked: desktop.visit(2)
                }
            }
        }

        Repeater {
            model: settings.visible ? 10 : 0
            Rectangle {
                required property int index
                x: settings.x + workspace.windowOffset - index * 2
                y: settings.y + 3 - index
                width: settings.width + index * 4
                height: settings.height + index * 3
                radius: settings.radius + index * 2
                color: "#08000000"
            }
        }
        Settings {
            id: settings
            objectName: "settings"
            parent: overview.item ? (overview.item as MissionControl).windowContainer : workspace
            transformOrigin: Item.TopLeft
            scale: overview.item ? parent.width / width : 1
            visible: desktop.opened && !desktop.minimized &&
                (desktop.spaces.current === desktop.spaces.windowSpace || workspace.leaving)
            transform: Translate { x: workspace.windowOffset }
            prefs: desktop.preferences
            sections: desktop.sections
            section: desktop.section
            canBack: desktop.cursor > 0
            canForward: desktop.cursor < desktop.history.length - 1
            width: desktop.zoomed ? workspace.width : Math.min(workspace.width, 720)
            height: Math.min(desktop.zoomed ? workspace.height : 672, workspace.height - 30 - desktop.edge)
            x: overview.item ? 0 : Math.round(Math.max(0, Math.min(workspace.width - width, (workspace.width-width)/2 + (desktop.zoomed ? 0 : desktop.dx))))
            y: overview.item ? 0 : Math.round(Math.max(30, Math.min(workspace.height - height - desktop.edge,
                (workspace.height-height-desktop.edge+30)/2 + (desktop.zoomed ? 0 : desktop.dy))))
            onDragged: (mx,my) => {
                if (desktop.zoomed) return
                desktop.dx = x + mx - (desktop.width-width)/2
                desktop.dy = y + my - (desktop.height-height-desktop.edge+30)/2
            }
            onDismiss: desktop.opened = false
            onMinimize: desktop.minimized = true
            onZoom: desktop.zoomed = !desktop.zoomed
            onNavigate: index => desktop.visit(index)
            onMoveHistory: direction => desktop.step(direction)
        }
        FocusScope {
            id: dock
            objectName: "dock"
            readonly property real size: Math.min(34 + prefs.dockSize * 40,
                ((desktop.vertical ? desktop.height - 44 : desktop.width) - 74) / 7)
            readonly property bool hidden: prefs.hideDock && !hover.hovered && !activeFocus
            visible: !desktop.vertical || !settings.visible || desktop.width >= settings.width + 2 * width + 12
            width: desktop.vertical ? size + 22 : (size + 8) * 7 + 10
            height: desktop.vertical ? (size + 8) * 7 + 10 : size + 22
            x: desktop.vertical ? (prefs.dockPosition === 1 ? 6 : parent.width-width-6) : (parent.width-width)/2
            y: desktop.vertical ? (parent.height-height+30)/2 : parent.height-height-6
            Rectangle {
                anchors.fill: parent
                radius: Math.min(25, dock.size * 0.4)
                color: Qt.alpha(prefs.panel, 0.15 + prefs.glass * 0.52)
                border.color: "#60ffffff"
            }
            opacity: hidden ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: prefs.motion; easing.type: Easing.OutCubic } }
            HoverHandler { id: hover; margin: 7 }
            Repeater {
                model: desktop.sections.concat(qsTr("Wallpapers folder"))
                CoveButton {
                    id: shortcut
                    required property int index
                    required property string modelData
                    objectName: "dock" + index
                    Accessible.name: modelData
                    x: desktop.vertical ? 10 : 9 + (width + 8) * index
                    y: desktop.vertical ? 9 + (height + 8) * index : 8
                    width: dock.size
                    height: width
                    z: hovered ? 2 : 1
                    onClicked: desktop.visit(index === 6 ? 3 : index)
                    Tile {
                        anchors.fill: parent
                        prefs: desktop.preferences
                        kind: shortcut.index
                        transformOrigin: desktop.vertical ? (desktop.preferences.dockPosition === 1 ? Item.Left : Item.Right) : Item.Bottom
                        scale: shortcut.hovered ? 1 + desktop.preferences.magnification * 0.75 : 1
                        Behavior on scale { NumberAnimation { duration: desktop.motion; easing.type: Easing.OutCubic } }
                    }
                    Rectangle {
                        visible: prefs.indicators && desktop.opened && desktop.section === shortcut.index
                        width: 4
                        height: 4
                        radius: 2
                        x: desktop.vertical ? -7 : (parent.width - width) / 2
                        y: desktop.vertical ? (parent.height - height) / 2 : parent.height + 5
                        color: prefs.ink
                    }
                }
            }
        }
    }
    Loader {
        id: overview
        anchors.fill: parent
        active: desktop.spaces.overview
        focus: active
        sourceComponent: MissionControl {
            prefs: desktop.preferences
            windowItem: settings
            windowOpen: desktop.opened && !desktop.minimized
        }
        onActiveChanged: if (!active) desktop.forceActiveFocus()
    }
    Shortcut { sequence: "Ctrl+Up"; onActivated: desktop.spaces.overview = !desktop.spaces.overview }
    Shortcut { sequence: "Ctrl+Left"; onActivated: desktop.spaces.select(desktop.spaces.current - 1) }
    Shortcut { sequence: "Ctrl+Right"; onActivated: desktop.spaces.select(desktop.spaces.current + 1) }
    Shortcut { enabled: !desktop.spaces.overview; sequence: "Alt+Left"; onActivated: desktop.step(-1) }
    Shortcut { enabled: !desktop.spaces.overview; sequence: "Alt+Right"; onActivated: desktop.step(1) }
    Shortcut { enabled: !desktop.spaces.overview; sequence: "Ctrl+,"; onActivated: desktop.visit(desktop.section) }
    Shortcut {
        sequence: "Escape"
        onActivated: {
            if (desktop.spaces.overview) desktop.spaces.overview = false
            else desktop.exitRequested()
        }
    }
}
