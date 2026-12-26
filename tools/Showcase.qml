pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "ui" as Ui

// Isolated gallery. Only the background panel and sample menu bar are staged.
ShellRoot {
    id: demo
    property bool locked: false
    property var defaults: ({})
    property var history: []
    property alias arrangement: arrangement
    property bool dark: true
    readonly property color ink: dark ? "white" : "#101525"
    property bool controls: true
    DockOrder { id: arrangement; home: Quickshell.env("HOME"); pins: ["folio","omarchy-browser","omarchy-terminal","omacalc","omawrite","zen-browser","omarchy-agent"] }
    function coveIcon(icon,id) { return Qt.resolvedUrl("icons/"+icon+".svg").toString() }
    PanelWindow {
        anchors { left: true; top: true; right: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        Image { anchors.fill: parent; source: demo.dark?"assets/arc-dark.png":"assets/arc-light.png"; fillMode: Image.PreserveAspectCrop }
        Rectangle {
            width: parent.width; height: 32
            color: demo.dark ? "#66040b20" : "#88ffffff"
            Row {
                x: 16; anchors.verticalCenter: parent.verticalCenter; spacing: 16
                Image { width: 22; height: 22; source: "assets/cove.svg" }
                Ui.Ink { text: "Files"; font.bold: true; color: demo.ink; font.pixelSize: 15; height: 22; verticalAlignment: Text.AlignVCenter }
                Ui.Ink { text: "1     2     3"; font.pixelSize: 14; color: demo.ink; height:22; verticalAlignment: Text.AlignVCenter }
            }
            Row {
                anchors { verticalCenter: parent.verticalCenter; right: parent.right; rightMargin: 16 }
                spacing: 8
                Repeater {
                    model: ["sound","battery","wifi","controls"]
                    Ui.StatusGlyph { required property string modelData; symbol: modelData; ink: demo.ink; level: .85 }
                }
                Ui.Ink { text: "Mon 8 Jun   9:41"; font.pixelSize: 15; color: demo.ink; height: 20; verticalAlignment: Text.AlignVCenter }
            }
        }
        Ui.SystemPanel {
            id: settings
            x: 122; y: 62; width: 820; height: 684
            function refresh() {
                load({wallpaper:5,appearance:demo.dark?1:0,compactStatus:true,wifi:true,tracking:0,scroll:1,padScroll:0.4})
            }
            Component.onCompleted: refresh()
        }
        Rectangle {
            anchors { right: parent.right; rightMargin: 18; top: parent.top; topMargin: 44 }
            width: 394; height: cc.implicitHeight+24
            radius: 25; color: demo.dark?"#f01e2030":"#f5f7faff"; border.color: "#66ffffff"
            opacity: demo.controls ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180 } }
            ControlCenter { id: cc; x:13; y:12; width:368; quiet:false; ink:demo.ink; placements: ({wifi:true,bluetooth:true,battery:true}) }
        }
    }
    Dock {
        host: demo; modelData: Quickshell.screens[0]
        config: ({position:"bottom",visibility:"always",pinned:arrangement.pins})
        options: ({dockSize:.62,dockFiles:true,magnification:.75,appearance:demo.dark?1:0})
    }
    IpcHandler {
        target: "gallery"
        function scene(page:int, dark:bool, controls:bool):void {
            demo.dark=dark
            demo.controls=controls
            settings.refresh()
            settings.visit(page)
        }
    }
}
