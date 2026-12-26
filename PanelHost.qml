pragma ComponentBehavior: Bound
import QtQuick

// Load the Wayland-only type when a card is opened. Bar previews and settings
// also run on the offscreen backend, which has no layer-shell implementation.
Item {
    id: host
    required property Item anchorItem
    required property var owner
    required property var bar
    required property var studio
    required property bool open
    required property int contentWidth
    required property int contentHeight
    property color reflection: "transparent"
    property int padding: 10
    required property Item page
    property var surface: null
    property var blurSource: null
    signal dismissed()
    Component.onCompleted: {
        const factory=Qt.createComponent(Qt.resolvedUrl("GlassPanel.qml"),Component.PreferSynchronous,host)
        if (factory.status!==Component.Ready) { console.error(factory.errorString()); owner.close(); return }
        surface=factory.createObject(host,{host:host})
        if (!surface) { owner.close(); return }
        page.parent=surface.bodyItem
    }
}
