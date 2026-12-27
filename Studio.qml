pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import Quickshell
import Quickshell.Io
import "ui" as Ui

Column {
    id: studio
    required property Ui.Preferences prefs
    required property bool pending
    signal request(string action,var options)
    readonly property var config: prefs.studio
    required property int tab
    function label(value) {
        return ({tl:"Top left",tr:"Top right",bl:"Bottom left",br:"Bottom right",off:"Off",wifi:"Wi-Fi",
                 overview:"Mission Control",control:"Control Center",desktop:"Show Desktop",full:"Full screen",
                 record:"Screen recording",settings:"System Settings",silent:"No badge",hidden:"Hide in Cove"})[value] ||
                 (value ? value.charAt(0).toUpperCase()+value.slice(1) : "")
    }

    // Only the owning settings page instantiates this pane and its data sources.
    readonly property bool writing: !!(current.item as Pane)?.writing
    Loader {
        id: current
        width: studio.width
        sourceComponent: [dockPane,glassPane,appPane,desktopPane,widgetPane,menuPane,shortcutPane,statusPane,backupPane][studio.tab] || null
    }

    component Pane: Column { spacing: 10; property bool writing: false }
    component Heading: Ui.Ink {
        x: 10; height: 24; verticalAlignment: Text.AlignBottom
        color: studio.prefs.ink; font.weight: Font.DemiBold
    }
    component Note: Ui.Ink {
        width: studio.width-20; x: 10; color: studio.prefs.muted
        wrapMode: Text.Wrap; font.pixelSize: 12
    }
    component Group: Rectangle {
        default property alias entries: rows.data
        width: studio.width; height: rows.height
        color: studio.prefs.group; radius: 12
        Column { id: rows; width: parent.width }
    }
    component RowBox: Item {
        id: row
        required property string title
        property real labelWidth: width*.44-16
        width: studio.width; height: Math.max(38,caption.implicitHeight+8)
        opacity: enabled ? 1 : .48
        Rectangle { visible: row.y>0; x: 10; width: row.width-20; height: 1; color: studio.prefs.line }
        Ui.Ink {
            id: caption
            x: 10; anchors.verticalCenter: parent.verticalCenter; width: row.labelWidth
            text: row.title; color: studio.prefs.ink; wrapMode: Text.Wrap
        }
    }
    component Toggle: RowBox {
        id: setting
        required property bool value
        signal changed(bool checked)
        labelWidth: width-66
        Switch {
            id: toggle
            Accessible.name: setting.title
            anchors.right: parent.right; anchors.rightMargin: 7; anchors.verticalCenter: parent.verticalCenter
            width: 42; height: 30
            checked: setting.value
            onToggled: setting.changed(checked)
            indicator: Rectangle {
                anchors.centerIn: parent; width: 36; height: 16; radius: 8
                color: toggle.checked ? studio.prefs.accent : studio.prefs.track
                border.width: toggle.visualFocus ? 2 : 0; border.color: studio.prefs.ink
                Rectangle {
                    x: toggle.checked ? 15 : 2; y: 1; width: 19; height: 14; radius: 7
                    color: "white"; border.color: "#14000000"
                    Behavior on x { NumberAnimation { duration: studio.prefs.motion; easing.type: Easing.OutCubic } }
                }
            }
        }
    }
    component Flag: Toggle {
        required property string key
        property bool fallback: false
        value: studio.config[key] ?? fallback
        onChanged: checked=>studio.prefs.customize(key,checked)
    }
    component Measure: RowBox {
        id: measure
        required property string key
        required property int fallback
        required property int limit
        readonly property int amount: studio.config[key] ?? fallback
        Ui.Adjust {
            prefs: studio.prefs
            x: parent.width*.44; width: Math.max(35,parent.width-x-80); anchors.verticalCenter: parent.verticalCenter
            value: measure.amount; to: measure.limit; stepSize: 1
            onMoved: studio.prefs.customize(measure.key,Math.round(value))
            Accessible.name: measure.title
        }
        Ui.Ink {
            anchors.right: parent.right; anchors.rightMargin: 10; height: parent.height; color: studio.prefs.muted
            text: measure.limit===100 ? qsTr("%1%").arg(measure.amount) : qsTr("%1 ms").arg(measure.amount)
        }
    }
    component Field: TextField {
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right; anchors.rightMargin: 10
        width: parent.width*.52; height: 28
        color: studio.prefs.ink; placeholderTextColor: studio.prefs.muted
        selectByMouse: true; font.family: "Adwaita Sans"; font.pixelSize: 13
        background: Rectangle { radius: 7; color: studio.prefs.panel; border.color: parent.activeFocus ? studio.prefs.accent : studio.prefs.line }
    }
    component DesktopNumber: SpinBox {
        anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
        editable: true; to: 9999
        height: 28; width: 134
        font.family: "Adwaita Sans"; font.pixelSize: 13
        palette.text: studio.prefs.ink; palette.buttonText: studio.prefs.ink
        palette.button: "transparent"; palette.mid: studio.prefs.track
        background: Rectangle { radius: 7; color: studio.prefs.panel; border.color: studio.prefs.line }
    }
    component Choice: RowBox {
        id: choice
        required property var options
        required property string selected
        signal picked(string option)
        Ui.Picker {
            prefs: studio.prefs
            id: picker
            anchors.right: parent.right; anchors.rightMargin: 9; anchors.verticalCenter: parent.verticalCenter
            width: Math.min(parent.width*.55,Math.max(122,implicitContentWidth+34))
            height: 28; rightPadding: 26; leftPadding: 2
            Accessible.name: choice.title
            model: choice.options.map(studio.label)
            currentIndex: choice.options.indexOf(choice.selected)
            onActivated: i=>choice.picked(choice.options[i])
            background: Rectangle {
                radius: 6; color: picker.hovered ? studio.prefs.line : "transparent"
                border.width: picker.visualFocus ? 2 : 0; border.color: studio.prefs.accent
            }
            contentItem: Ui.Ink {
                text: picker.displayText; color: studio.prefs.ink; horizontalAlignment: Text.AlignRight
            }
            indicator: Ui.Chevron { ink: studio.prefs.muted }
        }
    }
    component Pick: Choice {
        required property string key
        required property string entry
        property string fallback: options[0]
        selected: studio.config[key]?.[entry] ?? fallback
        onPicked: option=>studio.prefs.customizeEntry(key,entry,option)
    }
    component StudioButton: Ui.CoveButton {
        radius: 12; fill: studio.prefs.track; ink: studio.prefs.ink
    }
    component Picture: RowBox {
        id: picture
        required property string key
        required property string entry
        readonly property string file: studio.config[key]?.[entry] || ""
        labelWidth: width-buttons.width-24
        Row {
            id: buttons
            anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 6
            Image {
                width: picture.key==="icons" ? 26 : 42; height: 26; sourceSize.width: 96
                fillMode: Image.PreserveAspectCrop; clip: true; asynchronous: true
                source: picture.file ? "file://"+encodeURI(picture.file).replace(/#/g,"%23").replace(/\?/g,"%3F") : ""
            }
            StudioButton {
                text: qsTr("Choose…"); Accessible.name: qsTr("Choose %1").arg(picture.title)
                enabled: !!picture.entry
                onClicked: studio.chooseImage(picture.key,picture.entry)
            }
            StudioButton {
                text: picture.key==="icons" ? qsTr("Reset") : qsTr("Clear")
                Accessible.name: qsTr("Clear %1").arg(picture.title)
                enabled: !!picture.file
                onClicked: studio.prefs.customizeEntry(picture.key,picture.entry,null)
            }
        }
    }
    component DockPreview: Item {
        width: parent.width; height: 122
        Image { anchors.fill: parent; source: studio.prefs.preview; fillMode: Image.PreserveAspectCrop; sourceSize.width: 720; asynchronous: true; clip: true }
        Ui.DockGlass {
            anchors.centerIn: parent; width: Math.min(256,parent.width-10); height: 66
            dark: studio.prefs.dark; tint: (studio.config.dockGlass ?? studio.prefs.glass*100)/100
            solid: !!studio.config.solid || !!studio.config.contrast
            contrast: !!studio.config.contrast; adaptive: studio.config.adaptive!==false
            reflection: studio.config.dockAccent || "transparent"
            Row {
                anchors.centerIn: parent; spacing: 9
                Repeater {
                    model: ["folio","omarchy-browser","omawrite","omacalc"]
                    Ui.AppTile {
                        required property string modelData
                        name: modelData; icon: Qt.resolvedUrl("icons/"+modelData+".svg").toString()
                        width: Math.min(48,(studio.width-55)/4); options: studio.prefs
                    }
                }
            }
        }
    }

    Component {
        id: dockPane
        Pane {
            Group {
                Flag { key: "recentApps"; title: qsTr("Show recent applications") }
                Flag { key: "attention"; title: qsTr("Bounce for attention"); fallback: true }
                Measure { visible: studio.prefs.hideDock; key: "hideDelay"; title: qsTr("Hide delay"); fallback: 380; limit: 1500 }
            }
            Heading { text: qsTr("Timing") }
            Note { visible: !!studio.config.reduceMotion; text: qsTr("Reduce motion is on. Animation timing is paused.") }
            Group {
                Measure { key: "slideMs"; title: qsTr("Slide duration"); fallback: 170; limit: 500; enabled: !studio.config.reduceMotion }
                Measure { key: "waveMs"; title: qsTr("Magnification duration"); fallback: 130; limit: 300; enabled: !studio.config.reduceMotion }
                Measure { key: "motionMs"; title: qsTr("Minimize duration"); fallback: 265; limit: 600; enabled: !studio.config.reduceMotion }
            }
        }
    }
    Component {
        id: glassPane
        Pane {
            DockPreview {}
            Group {
                Flag { key: "adaptive"; title: qsTr("Adapt to wallpaper"); fallback: true }
                Flag { key: "solid"; title: qsTr("Reduce transparency") }
                Flag { key: "contrast"; title: qsTr("Increase contrast") }
            }
            Group {
                Measure { key: "dockGlass"; title: qsTr("Dock density"); fallback: Math.round(studio.prefs.glass*100); limit: 100 }
                Measure { key: "panelGlass"; title: qsTr("Panel density"); fallback: 65; limit: 100 }
                Measure { key: "widgetGlass"; title: qsTr("Widget density"); fallback: 76; limit: 100 }
            }
            Heading { text: qsTr("Custom colors") }
            Group {
                Repeater {
                    model: [["accent",qsTr("Settings accent")],["dockAccent",qsTr("Dock tint")],["panelAccent",qsTr("Control Center accent")]]
                    RowBox {
                        id: paint
                        required property var modelData
                        title: modelData[1]
                        readonly property string saved: studio.config[modelData[0]] || ""
                        Rectangle {
                            width: 16; height: 16; radius: 8; anchors.verticalCenter: parent.verticalCenter
                            anchors.right: colorEntry.left; anchors.rightMargin: 8
                            visible: !!paint.saved; color: paint.saved || "transparent"; border.color: studio.prefs.line
                        }
                        Field {
                            id: colorEntry
                            Accessible.name: paint.title
                            width: Math.min(115,parent.width*.42)
                            placeholderText: "#RRGGBB"
                            text: paint.saved; maximumLength: 7
                            onTextEdited: if (!text || /^#[0-9a-f]{6}$/i.test(text)) studio.prefs.customize(paint.modelData[0],text)
                            onEditingFinished: if (text!==paint.saved) text=Qt.binding(()=>paint.saved)
                        }
                    }
                }
            }
        }
    }

    Component {
        id: appPane
        Pane {
            Group { Flag { title: qsTr("Stage Manager"); key: "stage" } }
            Heading { text: qsTr("Application") }
            Ui.Picker {
                prefs: studio.prefs
                id: app
                indicator: Ui.Chevron { ink: studio.prefs.muted; anchors.rightMargin: 7 }
                Component.onCompleted: { currentIndex=-1; editText="" }
                width: parent.width; height: 32; editable: true; flat: true
                palette.text: studio.prefs.ink; palette.base: studio.prefs.panel; palette.dark: studio.prefs.muted
                font.family: "Adwaita Sans"; font.pixelSize: 13
                background: Rectangle {
                    radius: 8; color: studio.prefs.group
                    border.color: app.activeFocus ? studio.prefs.accent : studio.prefs.line
                }
                Accessible.name: qsTr("Application or window class")
                model: DesktopEntries.applications.values.map(a=>a.id).sort()
                onEditTextChanged: if (editText.length>200) editText=editText.slice(0,200)
                readonly property string key: editText.trim()
            }
            Note { text: qsTr("Choose an app or enter its window class.") }
            Group {
                enabled: !!app.key
                RowBox {
                    id: stageGroup
                    title: qsTr("Stage group")
                    Field {
                        maximumLength: 48; Accessible.name: stageGroup.title
                        text: studio.config.groups?.[app.key] || ""
                        placeholderText: qsTr("Group name")
                        onTextEdited: studio.prefs.customizeEntry("groups",app.key,text)
                    }
                }
                Pick {
                    title: qsTr("New window position"); key: "rules"; entry: app.key
                    options: ["off","left","right","tl","tr","bl","br","zoom","full"]
                }
                RowBox {
                    title: qsTr("Desktop"); labelWidth: width-number.width-20
                    DesktopNumber {
                        id: number
                        from: 0; value: studio.config.assign?.[app.key] || 0
                        Accessible.name: qsTr("Desktop")
                        onValueModified: studio.prefs.customizeEntry("assign",app.key,value || null)
                    }
                }
                Picture { title: qsTr("Custom icon"); key: "icons"; entry: app.key }
            }
            Note { text: qsTr("Desktop 0 lets the app open on any desktop. Right-click a Stage group to cycle through its windows.") }
            Group {
                Pick {
                    title: qsTr("Notifications"); key: "notices"; entry: app.key; enabled: !!app.key
                    options: ["default","silent","private","hidden"]
                }
            }
            Note { text: qsTr("No badge hides the Dock badge. Private hides notification details. Hide in Cove hides both. Omarchy still delivers alerts.") }
        }
    }

    Component {
        id: desktopPane
        Pane {
            Group {
                RowBox {
                    title: qsTr("Desktop number")
                    DesktopNumber {
                        id: desktop
                        from: 1
                        Accessible.name: qsTr("Desktop number")
                    }
                }
                RowBox {
                    title: qsTr("Name")
                    Field {
                        maximumLength: 48; Accessible.name: qsTr("Desktop name")
                        text: studio.config.names?.[desktop.value] || ""
                        placeholderText: qsTr("Desktop %1").arg(desktop.value)
                        onEditingFinished: studio.prefs.customizeEntry("names",String(desktop.value),text.trim())
                    }
                }
                Picture { title: qsTr("Wallpaper"); key: "walls"; entry: String(desktop.value) }
            }
            Heading { text: qsTr("Automatic wallpaper") }
            Group {
                Picture { title: qsTr("Light appearance"); key: "pair"; entry: "day" }
                Picture { title: qsTr("Dark appearance"); key: "pair"; entry: "night" }
            }
            Note { text: qsTr("A wallpaper set for a specific desktop takes priority over the light and dark pair.") }
            Heading { text: qsTr("Hot Corners") }
            Group {
                Toggle { title: qsTr("Enable Hot Corners"); value: studio.prefs.hotCorner; onChanged: checked=>studio.prefs.hotCorner=checked }
                Repeater {
                    model: [["tl",qsTr("Top left")],["tr",qsTr("Top right")],["bl",qsTr("Bottom left")],["br",qsTr("Bottom right")]]
                    Pick {
                        required property var modelData
                        key: "corners"; entry: modelData[0]; title: modelData[1]
                        options: ["off","overview","apps","desktop","settings","control"]
                        fallback: entry==="tl" ? "overview" : "off"; enabled: studio.prefs.hotCorner
                    }
                }
            }
        }
    }

    Component {
        id: widgetPane
        Pane {
            Group {
                Flag { key: "desktopFiles"; title: qsTr("Show files on the desktop") }
                Flag { key: "stacks"; title: qsTr("Group files into stacks"); enabled: !!studio.config.desktopFiles }
            }
            Note { text: qsTr("Select a desktop file and press Space for Quick Look.") }
            Group {
                Toggle {
                    title: qsTr("Show widgets on the desktop"); value: studio.prefs.desktopWidgets
                    onChanged: checked=>studio.prefs.desktopWidgets=checked
                }
                Repeater {
                    model: !studio.prefs.desktopWidgets ? [] : [["calendarWidget",qsTr("Calendar")],["mediaWidget",qsTr("Now Playing")],["weatherWidget",qsTr("Weather")],
                        ["clockWidget",qsTr("Clock")],["batteryWidget",qsTr("Battery")],["resources",qsTr("Activity")],["agenda",qsTr("Up Next")]]
                    Toggle {
                        required property var modelData
                        required property int index
                        readonly property string key: modelData[0]
                        title: modelData[1]
                        value: key==="weatherWidget" ? studio.prefs.weatherWidget : studio.config[key] ?? index<2
                        onChanged: checked=>{
                            if (checked) studio.prefs.desktopWidgets=true
                            if (key==="weatherWidget") studio.prefs.weatherWidget=checked
                            else studio.prefs.customize(key,checked)
                        }
                    }
                }
            }
            Note { visible: studio.prefs.desktopWidgets; text: qsTr("Weather uses wttr.in through Omarchy. Up Next includes reminders and local calendars.") }
            StudioButton { visible: studio.prefs.desktopWidgets && Object.keys(studio.config.positions || {}).length>0; text: qsTr("Reset widget positions"); onClicked: studio.prefs.customize("positions",{}) }
        }
    }

    Component {
        id: menuPane
        Pane {
            Group {
                Flag { key: "collapseTray"; title: qsTr("Put new tray apps in the drawer") }
                Flag { key: "globalMenu"; title: qsTr("Show application menus") }
            }
            Note { text: qsTr("Application menus appear when the active app exports a single DBusMenu.") }
            Heading { text: qsTr("Control Center shortcuts") }
            Group {
                Repeater {
                    model: 6
                    Choice {
                        required property int index
                        title: qsTr("Shortcut %1").arg(index+1)
                        readonly property var tools: studio.config.tools || ["record","reminder","clipboard","energy","appearance","settings"]
                        options: ["record","reminder","clipboard","energy","appearance","settings","wifi","bluetooth","display","sound"]
                        selected: tools[index]
                        onPicked: option=>{
                            const list=tools.slice(), old=list.indexOf(option)
                            if (old>=0) list[old]=list[index]
                            list[index]=option
                            studio.prefs.customize("tools",list)
                        }
                    }
                }
            }
            Note { text: qsTr("Choosing a shortcut that’s already in use swaps the two positions.") }
        }
    }

    Component {
        id: shortcutPane
        Pane {
            Group {
                Repeater {
                    model: [["overview",qsTr("Mission Control")],["apps",qsTr("Apps")],["desktop",qsTr("Show Desktop")],["control",qsTr("Control Center")]]
                    Pick {
                        required property var modelData
                        key: "shortcuts"; entry: modelData[0]; title: modelData[1]
                        options: ["off","F1","F2","F3","F4","F5","F6","F7","F8","F9","F10","F11","F12"]
                    }
                }
            }
            Note { text: qsTr("Hold Super + Shift with the selected key. Cove checks for conflicts before applying changes. Super + Space opens Omarchy.") }
            Note {
                color: studio.prefs.dark ? "#ffb68c" : "#973e0f"
                text: qsTr("Two actions share the same shortcut.")
                visible: {
                    const keys=Object.values(studio.config.shortcuts || {}).filter(k=>k!=="off")
                    return new Set(keys).size!==keys.length
                }
            }
        }
    }

    Component {
        id: statusPane
        Pane {
            writing: repair.running
            Heading { text: qsTr("Cove 0.24 beta") }
            Process {
                id: probe
                property var rows: []
                readonly property string adapter: decodeURIComponent(Qt.resolvedUrl("cove.py").toString().replace(/^(file|qs):\/\//,""))
                readonly property bool conflict: rows.some(row=>row[2]==="conflict")
                command: ["python3","-B",probe.adapter,"diagnostics"]
                running: true
                stdout: StdioCollector {
                    onStreamFinished: {
                        try { probe.rows=JSON.parse(text) } catch(e) { probe.rows=[["Diagnostics","Unavailable"]] }
                    }
                }
            }
            Process {
                id: repair
                property string message: ""
                command: ["python3","-B",probe.adapter,"repair-fonts"]
                stdout: StdioCollector {
                    onStreamFinished: {
                        try {
                            const result=JSON.parse(text)
                            if (result.status==="repaired")
                                repair.message=qsTr("Quit and reopen affected apps. Backup saved in %1").arg(result.backup)
                            else if (result.status==="clear") repair.message=qsTr("No repair needed.")
                            else repair.message=result.error || qsTr("Unable to verify the font cache.")
                        } catch(e) { repair.message=qsTr("Unable to run the font repair.") }
                        probe.running=true
                    }
                }
            }
            Group {
                Repeater {
                    model: probe.rows
                    RowBox {
                        required property var modelData
                        title: modelData[0]; height: Math.max(38,info.implicitHeight+12)
                        Ui.Ink {
                            id: info; x: parent.width*.44; width: parent.width-x-12; anchors.verticalCenter: parent.verticalCenter
                            text: parent.modelData[1]; color: studio.prefs.muted; wrapMode: Text.Wrap
                        }
                    }
                }
                Repeater {
                    model: Quickshell.screens
                    RowBox {
                        required property var modelData
                        title: modelData.name || qsTr("Display")
                        Ui.Ink {
                            x: parent.width*.44; height: parent.height; color: studio.prefs.muted
                            text: parent.modelData.width+" × "+parent.modelData.height+"    "+Math.round(parent.modelData.devicePixelRatio*100)+"%"
                        }
                    }
                }
            }
            Note {
                visible: probe.conflict
                text: qsTr("A user font index can hide system fonts in other apps. Repair moves this index and its links to a private backup and keeps your fonts and preferences.")
            }
            Flow {
                width: parent.width; spacing: 8
                StudioButton {
                    text: probe.running ? qsTr("Checking…") : qsTr("Run checks again")
                    enabled: !probe.running && !repair.running; onClicked: probe.running=true
                }
                StudioButton {
                    visible: probe.conflict
                    text: qsTr("Back up and repair")
                    enabled: !probe.running && !repair.running && !studio.pending
                    onClicked: repair.running=true
                }
            }
            Process {
                id: report
                command: ["python3","-B",probe.adapter,"support"]
                stdout: StdioCollector {
                    onStreamFinished: {
                        try { preview.text=JSON.parse(text).report || "" } catch (e) { preview.text="" }
                        if (!preview.text) report.message=qsTr("Report unavailable")
                    }
                }
                property string message: ""
            }
            Flow {
                width: parent.width; spacing: 8
                StudioButton {
                    text: qsTr("Preview safe report")
                    enabled: !report.running && !probe.running
                    onClicked: { preview.text=""; report.message=""; report.running=true }
                }
                StudioButton {
                    visible: !!preview.text
                    text: qsTr("Copy report")
                    onClicked: { preview.selectAll(); preview.copy(); preview.deselect(); report.message=qsTr("Copied") }
                }
                Ui.Ink { text: report.message; color: studio.prefs.muted; height: 25 }
            }
            TextEdit {
                id: preview
                textFormat: TextEdit.PlainText
                width: parent.width; readOnly: true; selectByMouse: true
                visible: !!text; color: studio.prefs.ink; font.pixelSize: 13; wrapMode: TextEdit.WrapAnywhere
                Accessible.name: qsTr("Diagnostic report preview")
            }
            Note { text: qsTr("Review the report before copying it. Nothing is sent automatically.") }
            Note { visible: text.length>0; text: repair.message; wrapMode: Text.WrapAnywhere; textFormat: Text.PlainText }
            Note { text: qsTr("Memory includes the entire Omarchy shell. Activity Monitor updates every two seconds while open. The Activity widget updates every three seconds.") }
        }
    }
    Component {
        id: backupPane
        Pane {
            Heading { text: qsTr("Cove settings") }
            Note { text: qsTr("Export applied Cove settings to a new JSON file. Import opens a draft for review. Wallpapers and icons stay on this computer.") }
            Flow {
                width: parent.width; spacing: 8
                StudioButton { text: qsTr("Export…"); enabled: !studio.pending; onClicked: transfer.createObject(studio,{fileMode: FileDialog.SaveFile}) }
                StudioButton {
                    text: copied.running ? qsTr("Copied") : qsTr("Copy summary")
                    enabled: !studio.pending
                    onClicked: {
                        const fields=["appearance","dockPosition","dockSize","dockScope","glass","barStyle","rounding","border","saverAfter","lockAfter"]
                        Quickshell.clipboardText=["# Cove",...fields.map(k=>"- "+k+" = "+studio.prefs[k])].join("\n")
                        copied.restart()
                    }
                    Timer { id: copied; interval: 1500 }
                }
                StudioButton { text: qsTr("Import…"); enabled: !studio.pending; onClicked: transfer.createObject(studio,{fileMode: FileDialog.OpenFile}) }
            }
            Heading { text: qsTr("Restore the desktop") }
            StudioButton {
                text: qsTr("Return to Omarchy…"); enabled: !studio.pending
                onClicked: Quickshell.execDetached(["quickshell","-p",decodeURIComponent(Qt.resolvedUrl("Welcome.qml").toString().replace(/^(file|qs):\/\//,""))])
            }
            StudioButton {
                id: fallback
                checkable: true
                text: checked ? qsTr("Hide terminal command") : qsTr("Show terminal command")
            }
            Note { visible: fallback.checked; text: qsTr("If the shell cannot load, run this command in your Hyprland session, then restart the shell.") }
            TextEdit {
                visible: fallback.checked; width: parent.width; readOnly: true; selectByMouse: true; wrapMode: TextEdit.WrapAnywhere
                textFormat: TextEdit.PlainText; text: "python3 -B ~/.config/omarchy/plugins/vahid.cove/cove.py recover"; color: studio.prefs.ink
            }
            Component {
                id: transfer
                FileDialog {
                    Component.onCompleted: open()
                    onRejected: destroy()
                    nameFilters: ["Cove settings (*.json)"]; defaultSuffix: "json"
                    onAccepted: {
                        studio.request(fileMode===FileDialog.SaveFile ? "export" : "import",{path:decodeURIComponent(selectedFile.toString().slice(7))})
                        destroy()
                    }
                }
            }
        }
    }
    function chooseImage(key,entry) {
        imageDialog.createObject(studio,{key:key,entry:entry})
    }
    Component {
        id: imageDialog
        FileDialog {
            Component.onCompleted: open()
            required property string key
            required property string entry
            nameFilters: ["Images (*.jpg *.jpeg *.png *.webp *.svg *.bmp)"]
            onRejected: destroy()
            onAccepted: {
                studio.prefs.customizeEntry(key,entry,decodeURIComponent(selectedFile.toString().slice(7)))
                destroy()
            }
        }
    }
}
