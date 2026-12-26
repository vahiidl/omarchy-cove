pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic

Column {
    id: page
    required property Preferences prefs
    required property int section
    spacing: 10
    readonly property var rows: prefs.controls.filter(row=>row.page === section &&
        (!["blurGlass","blurRough"].includes(row.key) || prefs.extra.blurMethod===1) &&
        (row.key!=="blurAcrylic" || prefs.extra.blurMethod===8))
    Ink {
        width: parent.width; wrapMode: Text.Wrap
        visible: page.section===0 && page.prefs.extra.blurMethod!==undefined
        color: page.prefs.muted; font.pixelSize: 12
        text: qsTr("Animated blur effects use more GPU power. Kawase is the standard effect.")
    }
    Ink {
        x: 8
        visible: page.rows.length > 0
        text: [qsTr("Glass & blur"),"","","",qsTr("Pointer focus"),qsTr("Gestures"),qsTr("Window management"),"",qsTr("Display & motion"),qsTr("Keyboard")][page.section] ?? ""
        font.weight: Font.DemiBold
    }
    Rectangle {
        width: parent.width
        height: 110
        visible: page.section === 8
        radius: 15
        color: page.prefs.accent
        clip: true
        Rectangle {
            x: parent.width*0.1; y: 12; width: parent.width*0.49; height: 77
            color: page.prefs.sidebar; radius: page.prefs.rounding
            opacity: (page.prefs.extra.inactiveAlpha ?? 1)*(page.prefs.extra.dimInactive ? 1-(page.prefs.extra.dim ?? 0) : 1)
            Ink { x: 15; y: 13; text: qsTr("Background"); color: page.prefs.ink }
        }
        Rectangle {
            x: parent.width*0.4; y: 27; width: parent.width*0.5; height: 74
            color: page.prefs.panel; radius: page.prefs.rounding
            opacity: page.prefs.extra.activeAlpha ?? 1
            Ink { anchors.centerIn: parent; text: qsTr("Active window"); color: page.prefs.ink }
        }
    }
    Rectangle {
        visible: page.rows.length > 0
        radius: 12
        color: page.prefs.group
        width: parent.width
        height: rows.implicitHeight
        Column {
            id: rows
            width: parent.width
            Repeater {
                model: page.rows
                Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property var domain: modelData.range
                    readonly property string key: modelData.key
                    readonly property bool scaleValue: domain.length === 3
                    readonly property var current: page.prefs.extra[key]
                    readonly property var labels: ({
                        blurMethod:["Kawase","Frost","Ripple","Drops","Water","Fluid jar","Prism","Heat shimmer","Acrylic","Aurora","Haze"],
                        padLock:["Off","On","Mode 2"],padThree:["Off","3 fingers","4 fingers"]
                    })[key]
                    width: page.width
                    height: scaleValue ? 61 : 42
                    Ink {
                        x: 12; y: row.scaleValue ? 9 : 0
                        height: row.scaleValue ? 18 : row.height
                        width: parent.width-95
                        text: row.modelData.title
                        color: page.prefs.ink
                    }
                    Ink {
                        visible: row.scaleValue
                        anchors.right: parent.right; anchors.rightMargin: 13
                        y: 9
                        color: page.prefs.muted
                        text: row.labels?.[row.current] || String(row.current ?? "")
                    }
                    Adjust {
                        x: 12; y: 29; width: parent.width-24
                        objectName: row.scaleValue ? row.key : ""
                        Accessible.name: row.modelData.title
                        visible: row.scaleValue
                        prefs: page.prefs
                        from: row.domain[0] ?? 0
                        to: row.domain[1] ?? 1
                        stepSize: row.domain[2] ?? 1
                        value: row.scaleValue ? row.current ?? 0 : 0
                        onMoved: page.prefs.setExtra(row.key,+value.toFixed(3))
                    }
                    Switch {
                        id: toggle
                        visible: !row.scaleValue
                        objectName: row.scaleValue ? "" : row.key
                        Accessible.name: row.modelData.title
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right; anchors.rightMargin: 8
                        width: 43; height: 30
                        checked: !row.scaleValue && !!row.current
                        onToggled: page.prefs.setExtra(row.key,checked)
                        indicator: Rectangle {
                            anchors.centerIn: parent
                            width: 36; height: 17; radius: 9
                            color: toggle.checked ? page.prefs.accent : page.prefs.track
                            Rectangle {
                                x: toggle.checked ? 19 : 1
                                y: 1; width: 16; height: 15; radius: 8; color: "white"
                                Behavior on x { NumberAnimation { duration: page.prefs.motion } }
                            }
                        }
                    }
                    Rectangle { x: 11; width: parent.width-22; height: 1; visible: row.index>0; color: page.prefs.line }
                }
            }
        }
    }
}
