pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Services.SystemTray
import "file:///usr/share/omarchy/shell/plugins/bar/widgets" as Native
import "file:///usr/share/omarchy/shell/plugins/bar/widgets/TrayModel.js" as TrayModel

// Keep Omarchy's own submenu stack and popup lifecycle. Cove owns placement.
Native.Tray {
    id: bridge
    visible: false
    function bucket(category) { return [] }
    readonly property var available: SystemTray.items.values.filter(item =>
        item.status!==Status.Passive && !bridge.ownedByOmarchy(item))
    function repeatActivation(item) { return TrayModel.activatesOnDoubleClick(item) }
    onAvailableChanged: if (trayMenuOpen && !available.includes(activeTrayItem)) close()
}
