pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import "ui" as CoveUi
import "ui/Keymap.js" as Keymap

Column {
    id: menu
    required property var keyboard
    signal dismiss()
    signal settings()
    property bool viewer: false
    property bool shift: false
    property var device: null
    property string source: ""
    readonly property color ink: Commons.Color.popups.text
    readonly property int current: keyboard?.layoutIndex || 0
    readonly property var names: Keymap.groups(source)
    readonly property var choices: device?.layout?.split(",") || []
    readonly property var letters: viewer ? Keymap.letters(source,symbols.text(),current) : ({})
    anchors.fill: parent
    spacing: 2

    function choose(index) {
        if (!device || index<0 || index>=choices.length || keyboard?.keyboardName!==device.name) return
        const names=keyboard.syncNames || []
        for (const name of names)
            Quickshell.execDetached(["hyprctl","switchxkblayout","--",name,String(index)])
        dismiss()
    }
    Process {
        running: true
        command: ["hyprctl","-j","devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const list=JSON.parse(text).keyboards
                    menu.device=list.find(k=>k.name===menu.keyboard?.keyboardName) || null
                } catch(e) { return }
                if (!menu.device?.layout) return
                const args=["xkbcli","compile-keymap"]
                for (const key of ["layout","variant","model","options","rules"]) {
                    const value=menu.device[key]
                    if (value && !String(value).startsWith("-")) args.push("--"+key,String(value))
                }
                compiler.command=args
                compiler.running=true
            }
        }
    }
    Process {
        id: compiler
        stdout: StdioCollector { onStreamFinished: menu.source=text }
    }
    FileView {
        id: symbols
        path: menu.viewer ? "/usr/include/xkbcommon/xkbcommon-keysyms.h" : ""
        printErrors: false
    }
    component Option: AbstractButton {
        id: option
        property string symbol: ""
        width: menu.width
        height: 31
        hoverEnabled: true
        contentItem: Item {
            CoveUi.Ink {
                width: 32; height: parent.height
                color: menu.ink; horizontalAlignment: Text.AlignHCenter
                text: option.symbol
                font.pixelSize: 16
            }
            CoveUi.Ink {
                x: 34; height: parent.height; width: parent.width-42
                color: menu.ink; text: option.text
                font.weight: option.symbol==="✓" ? Font.DemiBold : Font.Normal
            }
        }
        background: Rectangle {
            radius: 9
            color: option.down ? Qt.alpha(menu.ink,.19) : option.hovered || option.visualFocus ? Qt.alpha(menu.ink,.1) : "transparent"
        }
    }
    component Rule: Item {
        width: menu.width; height: 9
        Rectangle { anchors.centerIn: parent; height: 1; width: parent.width-14; color: Qt.alpha(menu.ink,.14) }
    }
    Column {
        visible: !menu.viewer
        width: parent.width; spacing: 1
        Repeater {
            model: menu.choices
            Option {
                required property string modelData
                required property int index
                symbol: index===menu.current ? "✓" : ""
                text: menu.names[index] || (index===menu.current ? menu.keyboard?.layoutFull : "") || modelData.toUpperCase()
                onClicked: menu.choose(index)
            }
        }
        Option {
            visible: !menu.choices.length && !!menu.keyboard?.layoutFull
            symbol: "✓"; text: menu.keyboard?.layoutFull || ""
            onClicked: menu.dismiss()
        }
        Option {
            visible: !!menu.keyboard?.multipleInputs
            text: qsTr("Next Input Method"); symbol: "↻"
            onClicked: { Commons.InputMethodState.cycle(); menu.dismiss() }
        }
        Rule {}
        Option {
            symbol: "☺"; text: qsTr("Emoji & Symbols")
            onClicked: { Quickshell.execDetached(["omarchy-menu-emoji"]); menu.dismiss() }
        }
        Option {
            symbol: "⌨"; text: qsTr("Show Keyboard Viewer")
            onClicked: menu.viewer=true
        }
        Rule {}
        Option { text: qsTr("Keyboard Settings…"); onClicked: menu.settings() }
    }
    Column {
        visible: menu.viewer
        width: parent.width
        spacing: 5
        Option {
            symbol: "‹"; text: menu.keyboard?.layoutFull || qsTr("Input Sources")
            onClicked: menu.viewer=false
        }
        CoveUi.Ink {
            visible: !menu.source; color: menu.ink
            text: qsTr("Keyboard map unavailable")
        }
        Repeater {
            model: menu.viewer && menu.source ? [["TLDE","AE",12],["","AD",12,"BKSL"],["","AC",11],["","AB",10]] : []
            Row {
                id: line
                required property var modelData
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 4
                Repeater {
                    model: [line.modelData[0],...Array.from({length:line.modelData[2]},(_,i)=>line.modelData[1]+String(i+1).padStart(2,"0")),line.modelData[3]].filter(Boolean)
                    Rectangle {
                        required property string modelData
                        width: Math.floor((menu.width-56)/13); height: 33; radius: 7
                        color: Qt.alpha(menu.ink,.11)
                        CoveUi.Ink {
                            anchors.centerIn: parent; color: menu.ink; font.pixelSize: 15
                            text: menu.letters[modelData]?.[menu.shift ? 1 : 0] || ""
                        }
                    }
                }
            }
        }
        Option {
            visible: !!menu.source
            symbol: menu.shift ? "✓" : "⇧"; text: qsTr("Shift")
            onClicked: menu.shift=!menu.shift
        }
    }
}
