pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import "MenuModel.js" as Menu

Column {
    id: editor
    required property Preferences prefs
    property int dragging: -1
    function label(key) { return key.startsWith("c:") ? labels[key.slice(2)] : Menu.title(key) }
    property int destination: -1
    property real pointer: 0
    readonly property int rowHeight: 42
    readonly property var keys: Menu.fullOrder(prefs.studio,prefs.menuWidgets,prefs.trayItems)
    readonly property var labels: ({settings:qsTr("Settings"),soundIcon:qsTr("Sound"),displayIcon:qsTr("Display"),
        clock:qsTr("Clock"),controls:qsTr("Control Center"),battery:qsTr("Battery"),bluetooth:qsTr("Bluetooth"),wifi:qsTr("Wi-Fi")})
    readonly property var placements: ["pinned","drawer","hidden"]
    readonly property var choices: [qsTr("Pin"),qsTr("Drawer"),qsTr("Hide")]
    spacing: 7
    function setting(key) { return key==="c:settings" ? "settingsIcon" : key.slice(2) }
    function mode(key) {
        if (key.startsWith("c:") && key!=="c:controls" && !prefs[setting(key)]) return "hidden"
        return Menu.mode(key,prefs.studio)
    }
    function choose(key,state) {
        if (key==="c:controls") return
        const modes=Object.assign({},prefs.studio.menuModes)
        if (key.startsWith("c:")) {
            prefs[setting(key)]=state!=="hidden"
            if (state==="hidden") delete modes[key]
            else modes[key]=state
        } else modes[key]=state
        prefs.studio=Object.assign({},prefs.studio,{menuOrder:keys,menuModes:modes})
    }
    function reorder(from,to) {
        if (from===to || to<0 || to>=keys.length) return
        prefs.customize("menuOrder",Menu.move(keys,from,to))
        Qt.callLater(()=>view.positionViewAtIndex(to,ListView.Contain))
    }
    function target() {
        destination=Math.max(0,Math.min(keys.length-1,Math.floor((pointer+view.contentY)/rowHeight)))
    }
    Ink { text: qsTr("Menu Bar Icons"); x: 10; font.weight: Font.DemiBold }
    Ink {
        width: parent.width-18; x: 10; font.pixelSize: 12; color: editor.prefs.muted
        wrapMode: Text.Wrap
        text: qsTr("Drag to reorder. The outer arrows move an icon to either end. Pin keeps it visible, Drawer puts it behind the chevron, and Hide removes it from the bar.")
    }
    TextField {
        id: search
        width: parent.width; height: 30
        placeholderText: qsTr("Find an app or control…")
        Accessible.name: placeholderText
        leftPadding: 12; color: editor.prefs.ink; placeholderTextColor: editor.prefs.muted
        background: Rectangle {
            radius: 9; color: editor.prefs.group
            border.color: search.activeFocus ? editor.prefs.accent : editor.prefs.line
        }
        onTextChanged: {
            const query=text.trim().toLowerCase()
            const i=editor.keys.findIndex(key=>editor.label(key).toLowerCase().includes(query) || key.slice(2).toLowerCase().includes(query))
            view.currentIndex=i
            if (i>=0) view.positionViewAtIndex(i,ListView.Center)
        }
    }
    Rectangle {
        width: parent.width; height: Math.min(7,editor.keys.length)*editor.rowHeight+8
        color: editor.prefs.group; radius: 13
        ListView {
            id: view
            anchors.fill: parent; anchors.margins: 4
            model: editor.keys
            boundsBehavior: Flickable.StopAtBounds
            clip: true; interactive: editor.dragging<0
            cacheBuffer: editor.dragging>=0 ? contentHeight : 320
            ScrollBar.vertical: ScrollBar { width: 7 }
            Timer {
                interval: 35; repeat: true
                running: editor.dragging>=0 && (editor.pointer<22 || editor.pointer>view.height-22)
                onTriggered: {
                    view.contentY=Math.max(0,Math.min(view.contentHeight-view.height,view.contentY+(editor.pointer<22 ? -12 : 12)))
                    editor.target()
                }
            }
            delegate: Item {
                id: row
                required property string modelData
                required property int index
                readonly property bool system: modelData.startsWith("c:")
                readonly property bool tray: modelData.startsWith("t:")
                readonly property string name: editor.label(modelData)
                readonly property var client: tray ? editor.prefs.trayItems.find(item=>Menu.trayKey(item)===modelData) : null
                readonly property bool fixed: modelData==="c:controls"
                readonly property bool nativeMode: system && !editor.prefs.compactStatus && !["c:controls","c:settings","c:clock"].includes(modelData)
                width: view.width-7; height: editor.rowHeight
                Rectangle {
                    anchors.fill: parent; radius: 8
                    color: editor.dragging===row.index || (search.text && row.ListView.isCurrentItem) ? Qt.alpha(editor.prefs.accent,.18) : "transparent"
                }
                Rectangle { x: 9; width: parent.width-16; height: 1; color: editor.prefs.line; visible: row.index>0 }
                Rectangle {
                    visible: editor.destination===row.index && editor.dragging>=0
                    width: parent.width; height: 2; color: editor.prefs.accent
                    y: editor.dragging<row.index ? parent.height-2 : 0
                }
                Ink { x: 7; height: parent.height; text: "≡"; font.pixelSize: 18; color: editor.prefs.muted }
                StatusGlyph {
                    visible: row.system
                    x: 24; width: 24; height: 18; anchors.verticalCenter: parent.verticalCenter
                    symbol: row.modelData.slice(2).replace("Icon",""); ink: editor.prefs.ink
                }
                Rectangle {
                    x: 27; width: 18; height: width; radius: 5; visible: !row.system; anchors.verticalCenter: parent.verticalCenter
                    color: thumbnail.status===Image.Ready ? "transparent" : Qt.alpha(editor.prefs.ink,.1)
                    Image { id: thumbnail; anchors.fill: parent; source: row.client?.icon || ""; sourceSize.width: 40; fillMode: Image.PreserveAspectFit }
                    Ink { anchors.centerIn: parent; text: row.name.charAt(0).toUpperCase(); visible: thumbnail.status!==Image.Ready; font.pixelSize: 11 }
                }
                Column {
                    x: 53; anchors.verticalCenter: parent.verticalCenter; width: Math.max(12,actions.x-x-3)
                    Ink { width: parent.width; text: row.name; font.weight: Font.Medium }
                    Ink { width: parent.width; font.pixelSize: 10; color: editor.prefs.muted
                        text: row.nativeMode ? qsTr("Native controls") : row.system ? qsTr("System") : row.tray ? (row.client ? qsTr("Tray app") : qsTr("Offline")) : row.modelData.slice(2,row.modelData.lastIndexOf(":")) }
                }
                MouseArea {
                    width: actions.x; height: parent.height; preventStealing: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: event=>{ editor.dragging=row.index; editor.destination=row.index; editor.pointer=mapToItem(view,0,event.y).y }
                    onPositionChanged: event=>{ if (pressed) { editor.pointer=mapToItem(view,0,event.y).y; editor.target() } }
                    onReleased: {
                        const from=editor.dragging, to=editor.destination
                        editor.dragging=-1; editor.destination=-1
                        if (from>=0) editor.reorder(from,to)
                    }
                    onCanceled: { editor.dragging=-1; editor.destination=-1 }
                }
                Row {
                    id: actions
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 3
                    Rectangle {
                        id: segments; width: editor.width<392 ? 124 : 155; height: 26; radius: 8
                        color: Qt.alpha(editor.prefs.ink,.065)
                        visible: !row.fixed && !row.nativeMode
                        Row {
                            anchors.centerIn: parent
                            Repeater {
                                model: editor.placements
                                CoveButton {
                                    id: choice
                                    required property string modelData
                                    required property int index
                                    width: (segments.width-4)*(index===1 ? .4 : .3); height: 22
                                    readonly property bool selected: editor.mode(row.modelData)===modelData
                                    objectName: row.modelData+"-"+modelData
                                    fill: selected ? editor.prefs.accent : "transparent"
                                    ink: selected ? editor.prefs.accentText : editor.prefs.ink
                                    text: editor.choices[index]
                                    Accessible.name: text+" "+row.name
                                    Accessible.checked: selected
                                    contentItem: Ink { text: choice.text; font.pixelSize: 11; color: choice.ink; horizontalAlignment: Text.AlignHCenter }
                                    onClicked: editor.choose(row.modelData,modelData)
                                }
                            }
                        }
                    }
                    Ink { visible: row.fixed; height: 26; text: qsTr("Always available"); font.pixelSize: 11; color: editor.prefs.muted }
                    CoveButton {
                        visible: editor.width>=422
                        width: 24; text: "⤒"; enabled: row.index>0; ink: editor.prefs.ink
                        Accessible.name: qsTr("Move %1 to the start").arg(row.name)
                        onClicked: editor.reorder(row.index,0)
                    }
                    CoveButton {
                        width: 24; text: "↑"; enabled: row.index>0; ink: editor.prefs.ink
                        Accessible.name: qsTr("Move %1 left").arg(row.name)
                        onClicked: editor.reorder(row.index,row.index-1)
                    }
                    CoveButton {
                        width: 24; text: "↓"; enabled: row.index<editor.keys.length-1; ink: editor.prefs.ink
                        Accessible.name: qsTr("Move %1 right").arg(row.name)
                        onClicked: editor.reorder(row.index,row.index+1)
                    }
                    CoveButton {
                        visible: editor.width>=422
                        width: 24; text: "⤓"; enabled: row.index<editor.keys.length-1; ink: editor.prefs.ink
                        objectName: row.modelData+"-last"
                        Accessible.name: qsTr("Move %1 to the end").arg(row.name)
                        onClicked: editor.reorder(row.index,editor.keys.length-1)
                    }
                }
            }
        }
    }
    Ink {
        x: 10; width: parent.width-18; color: editor.prefs.muted; font.pixelSize: 11; wrapMode: Text.Wrap
        text: qsTr("Apps appear while running. Device icons also follow availability and the activity settings below.")
    }
}
