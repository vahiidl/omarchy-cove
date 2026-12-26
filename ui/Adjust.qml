pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic

Slider {
    id: slider
    required property Preferences prefs
    property int ticks: 0
    implicitHeight: 24
    leftPadding: 1
    rightPadding: 1
    stepSize: 0.01
    background: Rectangle {
        x: slider.leftPadding
        y: Math.round((slider.height - height) / 2)
        width: slider.availableWidth
        height: 6
        radius: 3
        color: slider.prefs.track
        Rectangle {
            width: parent.width * slider.visualPosition
            height: parent.height
            radius: 3
            color: slider.prefs.accent
        }
        Repeater {
            model: slider.ticks
            Rectangle {
                required property int index
                x: 9 + index * (parent.width - 20) / Math.max(1, slider.ticks - 1)
                y: 9
                width: 2
                height: 2
                color: slider.prefs.muted
                opacity: 0.45
            }
        }
    }
    handle: Rectangle {
        x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
        y: (slider.height - height) / 2
        width: 20
        height: 16
        radius: 8
        color: slider.pressed ? "#f4f4f4" : "white"
        border.width: slider.visualFocus ? 2 : 1
        border.color: slider.visualFocus ? slider.prefs.accent : "#21000000"
        Rectangle {
            z: -1
            y: 1
            width: parent.width
            height: parent.height + 1
            radius: parent.radius
            color: "#14000000"
        }
    }
}
