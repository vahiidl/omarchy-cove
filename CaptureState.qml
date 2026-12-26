pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.Commons

// One instance per service or menu owner. Never retain a captured target name.
// Window captures include our own one-frame previews. Only monitor and region
// transitions can safely enable automatic shielding without a feedback loop.
Item {
    id: state
    property bool manual: false
    property bool locked: false
    property int sharing: 0
    readonly property bool protectedView: locked || manual || sharing>0 || recording
    readonly property bool recording: !!pid && verifiedPid===pid
    readonly property string pid: enabled && /^[1-9][0-9]*$/.test(marker.text.trim()) ? marker.text.trim() : ""
    property string verifiedPid: ""
    WatchedFile {
        id: marker
        path: state.enabled ? Quickshell.env("XDG_RUNTIME_DIR")+"/omarchy-screenrecord-pid" : ""
    }
    function checkRecorder() {
        if (!pid) { verifiedPid=""; return }
        if (!check.running) { check.pending=pid; check.running=true }
    }
    onPidChanged: Qt.callLater(checkRecorder)
    Process {
        id: check
        property string pending
        command: ["omarchy-capture-screenrecording","--status"]
        onExited: code=>{
            state.verifiedPid=code===0 && pending===state.pid ? pending : ""
            if (state.pid!==pending) Qt.callLater(state.checkRecorder)
        }
    }
    Timer { running: state.recording; repeat: true; interval: 5000; onTriggered: state.checkRecorder() }
    function captureEvent(data) {
        const parts=String(data).split(",",2)
        if (!["monitor","region","0","2"].includes(parts[1])) return
        if (parts[0]==="1") sharing++
        else if (parts[0]==="0") sharing=Math.max(0,sharing-1)
    }
    Connections {
        enabled: state.enabled
        target: Hyprland
        function onRawEvent(event) {
            if (event.name==="screencast") state.captureEvent(event.data)
        }
    }
}
