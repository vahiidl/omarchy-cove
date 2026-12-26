pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io

// One writer and session order for all monitors. The shell's watched
// configuration is authoritative once omarchy-dock commits the new pins.
Item {
    id: state
    required property var pins
    property int workspace: 0
    readonly property string directory: home+"/.local/state/omarchy/cove/"
    readonly property var local: {
        if (workspace>0) {
            try {
                const saved=JSON.parse(localFile.text())
                if (saved.id===workspace && Array.isArray(saved.pins) && saved.pins.every(id=>typeof id==="string")) return saved
            } catch (e) {}
        }
        return null
    }
    readonly property var effectivePins: local?.pins || pins
    FileView {
        id: localFile
        path: state.workspace>0 ? state.directory+"workspace-"+state.workspace+".json" : ""
        printErrors: false; blockAllReads: true; blockWrites: true; watchChanges: true
        onFileChanged: reload()
    }
    function togglePin(id) {
        const remove=effectivePins.includes(id)
        const next=remove ? effectivePins.filter(k=>k!==id) : effectivePins.concat(id)
        commit({pins:next,order:[],appsIndex,removed:remove?id:""})
    }
    required property string home
    property var order: []
    property var pending: null
    property var undoChange: null
    // One writer is shared by all screens. Only the hovered Undo button
    // can pause this timer, and leaving it gives a brief click grace period.
    property var undoOwner: null
    function holdUndo(owner,hold) {
        if (hold && undoChange) {
            undoOwner=owner
            undoExpiry.stop()
        } else if (undoOwner===owner) {
            undoOwner=null
            if (undoChange) { undoExpiry.interval=500; undoExpiry.restart() }
        }
    }
    Timer { id: undoExpiry; interval: 2000; onTriggered: state.undoChange=null }
    onUndoChangeChanged: if (!undoChange) { undoOwner=null; undoExpiry.stop() }
    function undo() {
        if (undoChange && !busy) commit(undoChange)
    }
    readonly property bool busy: pending !== null
    readonly property int appsIndex: {
        if (workspace>0) return local?.appsIndex ?? -1
        const value = Number(position.text())
        return position.text().trim() && Number.isInteger(value) && value>=0 ? value : -1
    }
    FileView {
        id: position
        path: state.home+"/.local/state/omarchy/cove/apps-position"
        printErrors: false
        blockAllReads: true
        blockWrites: true
    }
    property string lastPins: ""
    onWorkspaceChanged: { order=[]; undoChange=null; pending=null }
    onEffectivePinsChanged: {
        const value = JSON.stringify(effectivePins)
        if (value===lastPins) return
        lastPins = value
        undoChange=null
        if (pending && JSON.stringify(pending.pins)===value) {
            finish(pending)
        } else {
            order = []
            pending = null
        }
    }
    function finish(change) {
        undoChange=change.undo || null
        if (undoChange && !undoOwner) { undoExpiry.interval=2000; undoExpiry.restart() }
        order = change.order
        if (!workspace && appsIndex!==change.appsIndex) position.setText(String(change.appsIndex))
        pending = null
        timeout.stop()
    }
    function commit(change) {
        if (!change || busy || writer.running) return
        if (workspace>0) {
            localFile.setText(JSON.stringify({id:workspace,pins:change.pins,appsIndex:change.appsIndex}))
            finish(change)
            return
        }
        if (JSON.stringify(change.pins)===JSON.stringify(pins)) {
            finish(change)
            return
        }
        // The CLI strips .desktop and splits lines. Never normalize a user's
        // existing unusual IDs or silently drop duplicates on a drag.
        if (new Set(change.pins).size!==change.pins.length ||
                change.pins.some(id=>typeof id!=="string" || !id || /[\r\n\x00]|\.desktop$/.test(id))) {
            console.warn("Cove cannot safely reorder these desktop IDs")
            return
        }
        pending = change
        order = change.order
        writer.command = !change.pins.length && change.removed ? ["omarchy-dock","unpin",change.removed] : ["omarchy-dock","pinned",...change.pins]
        writer.running = true
        timeout.restart()
    }
    function failed() {
        if (!pending) return
        pending = null
        order = []
        console.warn("Cove could not save the Dock order")
    }
    Timer { id: timeout; interval: 4000; onTriggered: state.failed() }
    Process { id: writer; onExited: code=>{ if (code!==0) state.failed() } }
}
