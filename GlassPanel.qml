pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Commons as Commons

// A small layer surface gives the compositor the precise card bounds.
// A separate layer identity also works when bar fill is set to Transparent.
PanelWindow {
    id: panel
    required property var host
    readonly property Item anchorItem: host.anchorItem
    readonly property var owner: host.owner
    readonly property var bar: host.bar
    readonly property var studio: host.studio
    readonly property bool open: host.open
    readonly property int padding: host.padding
    property alias bodyItem: body
    property int gap: 7
    readonly property int halo: 6
    readonly property int cardWidth: fittedContentWidth(host.contentWidth)
    property bool armed: false
    readonly property var origin: anchorItem?.QsWindow.window || null
    readonly property bool opaque: !!studio.solid || !!studio.contrast || !(host.blurSource || blur).available
    readonly property real density: Math.max(0,Math.min(1,(studio.panelGlass ?? 65)/100))
    readonly property color ink: Commons.Color.popups.text
    readonly property bool dark: ink.hslLightness>.5
    readonly property color reflection: host.reflection
    readonly property real adapt: !opaque && studio.adaptive!==false ? reflection.a : 0
    readonly property real glare: adapt*(dark ? reflection.hslLightness : 1-reflection.hslLightness)
    readonly property int inset: Math.max(0,(bar?.barSize || 0)+gap)
    readonly property int left: {
        if (!anchorItem || !origin || !screen) return gap
        const local=anchorItem.mapToItem(origin.contentItem,anchorItem.width/2,0)
        return Math.max(gap,Math.min(screen.width-cardWidth-gap,Math.round(local.x-cardWidth/2)))
    }
    function fittedContentWidth(n) { return Math.min(n,Math.max(1,(screen?.width || 1024)-2*gap)) }
    function fittedContentHeight(n) { return Math.min(Math.ceil(n)+2*padding,Math.max(1,(screen?.height || 768)-inset-gap)) }
    screen: origin?.screen || Quickshell.screens[0]
    visible: (open || progress>0) && !!origin && !!bar && !bar.sessionLocked
    mask: Region { item: panel.open ? panel.surface : null }
    color: "transparent"
    implicitWidth: cardWidth+2*halo
    implicitHeight: fittedContentHeight(host.contentHeight)+2*halo
    anchors { left: true; top: true }
    margins { left: panel.left-panel.halo; top: panel.inset-panel.halo }
    WlrLayershell.namespace: "cove-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0

    property BlurState blurState: BlurState { id: blur; enabled: !panel.host.blurSource }
    property Timer delay: Timer { interval: 60; onTriggered: { panel.armed=panel.visible; if (panel.armed) body.forceActiveFocus() } }
    property HyprlandFocusGrab focusGrab: HyprlandFocusGrab {
        active: panel.open && panel.armed && panel.visible && !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
        windows: [panel]
        onCleared: if (panel.armed && panel.visible) panel.owner.close()
    }
    property real progress: 0
    property bool ready: false
    function transition() {
        if (!ready) return
        if (open) {
            if (bar) bar.requestPopout(owner)
            delay.restart()
        } else {
            delay.stop()
            armed=false
            if (bar) bar.releasePopout(owner)
        }
        progress=open ? 1 : 0
        if (!open && !progress) Qt.callLater(dispose)
    }
    function dispose() { if (host && !open && !progress) host.dismissed() }
    onOpenChanged: transition()
    Component.onCompleted: { ready=true; transition() }
    Behavior on progress {
        NumberAnimation {
            duration: panel.studio.reduceMotion ? 0 : Commons.Style.duration(panel.open ? 180 : 110)
            easing.type: Easing.OutCubic
            onRunningChanged: if (!running && !panel.open) Qt.callLater(panel.dispose)
        }
    }
    Component.onDestruction: if (bar && bar.activePopout===owner) bar.releasePopout(owner)
    property Item surface: Rectangle {
        parent: panel.contentItem
        anchors.fill: parent
        enabled: panel.open
        opacity: panel.progress
        transformOrigin: Item.Top
        scale: .965+.035*panel.progress
        anchors.margins: panel.halo
        anchors.topMargin: panel.halo-5*(1-panel.progress)
        anchors.bottomMargin: 2*panel.halo-anchors.topMargin
        color: Qt.alpha(Commons.Color.popups.background,panel.opaque ? 1 : Math.min(.96,.45+.47*panel.density+.15*panel.glare))
        radius: Math.min(25,height/2)
        border.width: panel.studio.contrast ? 2 : 1
        border.color: Qt.alpha(panel.ink,panel.studio.contrast ? .66 : panel.dark ? .26 : .16)
        // The soft edge stays below Hyprland's blur threshold. Keep it
        // outside both the content and the input region.
        Repeater {
            model: panel.studio.contrast ? 0 : 5
            Rectangle {
                required property int index
                anchors.fill: parent; anchors.margins: -index-1
                radius: parent.radius+index+1
                color: "transparent"; border.width: 1
                border.color: Qt.rgba(0,0,.045,.12-.022*index)
            }
        }
        Rectangle {
            anchors.fill: parent; anchors.margins: 1; radius: parent.radius-1
            gradient: Gradient {
                GradientStop { position: 0; color: panel.dark ? "#24ffffff" : "#62ffffff" }
                GradientStop { position: .14; color: panel.dark ? "#09ffffff" : "#18ffffff" }
                GradientStop { position: 1; color: "#05000000" }
            }
        }
        Rectangle {
            anchors.fill: parent; anchors.margins: 1; radius: parent.radius-1
            color: Qt.alpha(panel.reflection,.052*panel.adapt)
            visible: panel.adapt>0
        }
        Item {
            id: body
            anchors.fill: parent; anchors.margins: panel.padding
            clip: true; focus: true
            LayoutMirroring.enabled: Commons.I18n.rightToLeft
            LayoutMirroring.childrenInherit: true
            Keys.onEscapePressed: panel.owner.close()
        }
    }
}
