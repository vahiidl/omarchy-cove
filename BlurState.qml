pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Respect the user's global switch, including software-rendering and power
// policies. One query on load and on config changes, no running poll.
Item {
    id: state
    property bool available: false
    function refresh() {
        if (probe.running) { probe.again=true; return }
        if (enabled && Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")) probe.running=true
        else available=false
    }
    Component.onCompleted: Qt.callLater(refresh)
    onEnabledChanged: Qt.callLater(refresh)
    Process {
        id: probe
        property bool again: false
        command: ["hyprctl","-j","getoption","decoration:blur:enabled"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { state.available=JSON.parse(text).bool===true }
                catch(e) { state.available=false }
            }
        }
        onExited: code=>{
            if (code!==0) state.available=false
            if (again) { again=false; Qt.callLater(state.refresh) }
        }
    }
    Connections {
        enabled: state.enabled
        target: Hyprland
        function onRawEvent(event) { if (event.name==="configreloaded") Qt.callLater(state.refresh) }
    }
}
