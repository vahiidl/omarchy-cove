pragma ComponentBehavior: Bound
import QtQuick

// Hyprland blurs cove-dock behind pixels whose alpha exceeds 0.30.
// Keep the body above the threshold and the outside shadow well below it.
Item {
    id: glass
    required property bool dark
    required property real tint
    property bool solid: false
    property bool contrast: false
    property bool adaptive: true
    property color reflection: "transparent"
    readonly property real curve: Math.min(width,height)*0.32
    readonly property real density: solid ? .99 : .32+.21*tint+(adaptive && reflection.a ? .16*(dark ? reflection.hslLightness : 1-reflection.hslLightness) : 0)
    Repeater {
        model: 4
        Rectangle {
            required property int index
            anchors.fill: parent
            anchors.margins: -index-1
            radius: glass.curve+index+1
            color: Qt.rgba(0.02,0.03,0.06,0.035-0.006*index)
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: glass.curve
        gradient: Gradient {
            GradientStop { position: 0; color: glass.dark ? Qt.rgba(0.52,0.54,0.60,glass.density) : Qt.rgba(1,1,1,glass.density+0.19) }
            GradientStop { position: 0.11; color: glass.dark ? Qt.rgba(0.25,0.26,0.31,glass.density) : Qt.rgba(0.97,0.98,1,glass.density+0.08) }
            GradientStop { position: 0.62; color: glass.dark ? Qt.rgba(0.13,0.14,0.18,glass.density) : Qt.rgba(0.86,0.89,0.96,glass.density) }
            GradientStop { position: 0.95; color: glass.dark ? Qt.rgba(0.22,0.23,0.27,glass.density) : Qt.rgba(0.92,0.94,1,glass.density+0.06) }
            GradientStop { position: 1; color: glass.dark ? Qt.rgba(0.38,0.40,0.45,glass.density) : Qt.rgba(1,1,1,glass.density+0.08) }
        }
    }
    Rectangle {
        anchors.fill: parent; radius: glass.curve
        color: glass.reflection
        opacity: .18*(1-glass.tint*.5)
    }
    // Geometry changes every frame during magnification. Keep the rim in the scene graph.
    Rectangle {
        anchors.fill: parent; radius: glass.curve
        color: "transparent"; border.width: glass.contrast ? 2 : 1
        border.color: glass.contrast ? (glass.dark ? "#ceffffff" : "#b0000000") : glass.dark ? "#54ffffff" : "#91ffffff"
    }
    Rectangle {
        anchors.top: parent.top; anchors.horizontalCenter: parent.horizontalCenter
        width: Math.max(0,parent.width-glass.curve*2); height: 1
        color: "#54ffffff"
    }
}
