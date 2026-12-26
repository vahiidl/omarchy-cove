pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import "Hubs.js" as Hubs

FocusScope {
    id: panel
    signal dismiss()
    signal minimize()
    signal zoom()
    signal arrange(string action)
    signal save(var changes)
    property alias prefs: model
    property bool busy: false
    property bool ready: false
    property string message: qsTr("Reading system settings…")
    property var history: [0]
    property int index: 0
    property var initialValues: ({})
    readonly property var direct: ["studio","compactStatus","battery","percentage","settingsIcon","dateVisible","time24","noticeBodies","noticeHistory","lockAfter","saverAfter","appearance","glass","accentIndex","highlight","iconStyle",
        "scrollBars","wallpaper","dockPosition","hideDock","dockSize","magnification","dockBadges","dockDownloads","dockTrash","desktopWidgets","hotCorner","overviewGesture","dockScope","downloadsView","weatherWidget","wifiActive","bluetoothActive","batteryActive","displayIconActive","soundIconActive","autoAppearance","wallpaperClick","windowPreviews","separatePins","indicators","windowLayout","defaultLayout","barStyle","seconds",
        "wifi","bluetooth","displayIcon","soundIcon","clock","rounding","border","shadows","natural","padNatural","tap"]
    property var sections: [qsTr("Appearance"),qsTr("Desktop & Dock"),qsTr("Menu Bar"),
        qsTr("Wallpaper"),qsTr("Mouse"),qsTr("Trackpad"),qsTr("Windows"),
        qsTr("General"),qsTr("Accessibility"),qsTr("Keyboard"),qsTr("Wi-Fi"),qsTr("Bluetooth"),
        qsTr("Displays"),qsTr("Sound"),qsTr("Notifications"),qsTr("Energy"),qsTr("Customize"),qsTr("Diagnostics")].concat(Hubs.pages.map(p=>p[1]))
    palette.windowText: model.ink
    palette.text: model.ink
    palette.buttonText: model.ink
    palette.window: model.panel
    palette.base: model.panel
    palette.button: model.group
    palette.highlight: model.accent
    palette.highlightedText: model.accentText
    focus: true
    Preferences { id: model; live: true; pageNames: panel.sections }

    function values() {
        const v = Object.assign({},model.extra)
        for (const k of direct) v[k] = model[k]
        v.tracking = +(model.tracking * 2 - 1).toFixed(3)
        v.scroll = +(0.1 + model.scroll * 2.9).toFixed(3)
        v.padScroll = +(0.1 + model.padScroll * 2.9).toFixed(3)
        v.left = model.secondary === 1
        v.twoFinger = model.padSecondary === 1
        return v
    }
    function load(v) {
        model.studio=v.studio || {}
        if (v.menuWidgets) model.menuWidgets=v.menuWidgets
        if (v.controls) model.controls = v.controls
        if (v.recent) model.recent=v.recent
        if (v.savedProfiles) model.savedProfiles=v.savedProfiles
        const extra = {}
        for (const row of model.controls) extra[row.key] = v[row.key]
        model.extra = extra
        for (const k of direct) if (k in v) model[k] = v[k]
        model.tracking = (v.tracking + 1)/2
        model.scroll = (v.scroll - 0.1)/2.9
        model.padScroll = (v.padScroll - 0.1)/2.9
        model.secondary = v.left ? 1 : 0
        model.padSecondary = v.twoFinger ? 1 : 0
        initialValues = values()
        ready = true
        message = ""
    }
    function changes() {
        const v = values()
        for (const k of Object.keys(v)) if (v[k] === initialValues[k]) delete v[k]
        return v
    }
    function details() {
        const updated=changes()
        const rows=[]
        function add(k,a,b) {
            if (JSON.stringify(a)===JSON.stringify(b)) return
            const label=model.controls.find(r=>r.key===k)?.title || k.replace(/([A-Z])/g," $1").replace(/^./,s=>s.toUpperCase())
            function field(v) {
                if (typeof v==="boolean") return v ? qsTr("On") : qsTr("Off")
                if (v===undefined) return qsTr("Default")
                const names={appearance:["Light","Dark"],dockScope:["Current desktop","All desktops"],dockPosition:["Bottom","Left","Right"],
                    barStyle:["Transparent","Frosted","Opaque"],wallpaper:["Gold","Lake","Coast","Arc Light","Arc Dark","Automatic"]}
                if (names[k]?.[v]) return names[k][v]
                if (Array.isArray(v)) return k==="favorites" ? v.map(i=>panel.sections[i]).join(", ") : v.join(", ")
                return typeof v==="object" ? JSON.stringify(v) : String(v)
            }
            rows.push({label,previous:field(a),next:field(b)})
        }
        for (const key of Object.keys(updated)) {
            if (key==="studio") {
                const before=initialValues.studio || {}
                for (const name of new Set([...Object.keys(before),...Object.keys(updated.studio)])) add(name,before[name],updated.studio[name])
            } else add(key,initialValues[key],updated[key])
        }
        return rows
    }
    readonly property bool dirty: ready && Object.keys(changes()).length > 0
    function visit(i) {
        if (history[index] === i) return
        history = history.slice(0,index+1).concat(i).slice(-48)
        index = history.length - 1
    }
    Rectangle { anchors.fill: parent; color: model.panel }
    Settings {
        id: settings
        anchors.fill: parent
        actionInset: actions.visible ? 63 : 0
        enabled: panel.ready && !panel.busy
        prefs: model
        section: panel.history[panel.index] ?? 0
        sections: panel.sections
        canBack: panel.index > 0
        canForward: panel.index < panel.history.length - 1
        onNavigate: i => panel.visit(i)
        onMoveHistory: dir => panel.index += dir
        onDismiss: panel.dismiss()
        onZoom: panel.zoom()
        onArrange: action=>panel.arrange(action)
        onMinimize: panel.minimize()
    }
    Popup {
        id: review
        objectName: "reviewDialog"
        width: Math.min(484,panel.width-36); height: Math.min(406,panel.height-40)
        anchors.centerIn: parent; modal: true; focus: true; padding: 18
        background: Rectangle { radius: 19; color: model.panel; border.color: model.line }
        contentItem: Column {
            spacing: 10
            Ink { text: qsTr("Review changes"); font.pixelSize: 18; font.weight: Font.DemiBold; color: model.ink }
            ListView {
                width: parent.width; height: parent.height-86; spacing: 7; clip: true
                model: review.visible ? panel.details() : []
                ScrollBar.vertical: ScrollBar {}
                delegate: Rectangle {
                    required property var modelData
                    color: panel.prefs.group; radius: 12; width: ListView.view.width; height: info.height+20
                    Column {
                        id: info; x: 12; y: 10; width: parent.width-24; spacing: 4
                        Ink { width: parent.width; text: modelData.label; color: panel.prefs.ink; font.weight: Font.DemiBold }
                        Ink { width: parent.width; text: qsTr("Current  %1").arg(modelData.previous); color: panel.prefs.muted; wrapMode: Text.WrapAnywhere }
                        Ink { width: parent.width; text: qsTr("New  %1").arg(modelData.next); color: panel.prefs.ink; wrapMode: Text.WrapAnywhere }
                    }
                }
            }
            CoveButton { text: qsTr("Done"); fill: model.accent; ink: model.accentText; radius: 15; width: 84; height: 30; anchors.right: parent.right; onClicked: review.close() }
        }
    }
    Rectangle {
        id: actions
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 12
        anchors.left: parent.left
        anchors.leftMargin: settings.side + 14
        anchors.right: parent.right
        anchors.rightMargin: 14
        visible: panel.dirty || panel.busy || (!!panel.message && panel.message !== qsTr("Applied"))
        height: 48
        radius: 15
        color: model.group
        border.color: model.line
        Ink {
            x: 16
            height: parent.height
            width: parent.width - (buttons.visible ? 274 : 32)
            text: panel.busy ? qsTr("Applying settings…") : (panel.dirty && panel.message === qsTr("Applied") ? "" : panel.message) ||
                (panel.dirty ? qsTr("Unsaved changes") : "")
            wrapMode: Text.Wrap
            maximumLineCount: 2
            font.pixelSize: 12
            color: model.muted
        }
        Row {
            id: buttons
            visible: panel.dirty
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            CoveButton {
                text: qsTr("Review"); objectName: "review"
                height: 28; radius: 14; fill: model.panel; onClicked: review.open()
            }
            CoveButton {
                text: qsTr("Revert")
                width: 76; height: 28; radius: 14
                enabled: panel.dirty && !panel.busy
                fill: model.panel
                onClicked: panel.load(panel.initialValues)
            }
            CoveButton {
                objectName: "apply"
                text: qsTr("Apply")
                width: 76; height: 28; radius: 14
                ink: model.accentText
                fill: model.accent
                enabled: panel.dirty && !panel.busy
                onClicked: panel.save(panel.changes())
            }
        }
    }
    Shortcut { sequence: "Escape"; enabled: !review.visible; onActivated: panel.dismiss() }
    Shortcut { sequence: "Alt+Left"; enabled: settings.canBack; onActivated: panel.index-- }
    Shortcut { sequence: "Alt+Right"; enabled: settings.canForward; onActivated: panel.index++ }
}
