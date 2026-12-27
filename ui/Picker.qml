pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic

// Keep ComboBox's keyboard navigation, type-ahead and editable input.
ComboBox {
    id: picker
    required property Preferences prefs
    readonly property int rowHeight: 29
    readonly property var host: Window.window
    font.family: "Adwaita Sans"
    font.pixelSize: 13
    palette.text: prefs.ink
    palette.buttonText: prefs.ink
    rightPadding: 24
    indicator: Chevron { ink: picker.prefs.muted; anchors.rightMargin: 5 }
    delegate: ItemDelegate {
        id: option
        required property int index
        required property string modelData
        width: ListView.view.width
        height: picker.rowHeight
        highlighted: picker.highlightedIndex === index
        Accessible.name: modelData
        Accessible.checked: picker.currentIndex === index
        leftPadding: 25
        rightPadding: 12
        verticalPadding: 0
        background: Rectangle {
            radius: 7
            color: option.highlighted ? picker.prefs.accent : "transparent"
        }
        contentItem: Ink {
            id: label
            text: option.modelData
            color: option.highlighted ? picker.prefs.accentText : picker.prefs.ink
            font.weight: picker.currentIndex === option.index ? Font.Medium : Font.Normal
            Ink {
                x: -22; width: 19; height: parent.height
                horizontalAlignment: Text.AlignHCenter
                color: label.color
                text: "✓"; font.weight: Font.DemiBold
                visible: picker.currentIndex === option.index
            }
        }
        ToolTip.visible: hovered && label.truncated
        ToolTip.delay: 450
        ToolTip.text: modelData
    }
    popup: Popup {
        id: menu
        margins: 8
        padding: 5
        width: Math.min(Math.max(184, picker.width), Math.max(0, (picker.host?.width ?? 16)-16))
        height: Math.min(picker.rowHeight * Math.min(10, picker.count) + 2*padding, Math.max(0, (picker.host?.height ?? 16)-16))
        x: picker.width-width
        y: picker.editable ? picker.height+3 : (picker.height-picker.rowHeight)/2-padding
            - Math.max(0,Math.min(picker.currentIndex,9))*picker.rowHeight
        background: Rectangle {
            radius: 12
            color: picker.prefs.dark ? "#39393d" : "#fcfcfd"
            border.color: picker.prefs.dark ? "#42ffffff" : "#26000000"
            Rectangle {
                z: -1; x: -1; y: 2
                width: parent.width+2; height: parent.height+1
                radius: 13; color: "#24000000"
            }
        }
        contentItem: ListView {
            clip: true
            model: menu.visible ? picker.delegateModel : null
            currentIndex: picker.highlightedIndex
            highlightMoveDuration: 0
            boundsBehavior: Flickable.StopAtBounds
            ScrollIndicator.vertical: ScrollIndicator {}
        }
    }
}
