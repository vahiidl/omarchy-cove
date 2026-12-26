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
    required property bool diagnostics
    required property bool pending
    signal request(string action,var options)
    readonly property var config: prefs.studio
    property int tab: 0
    function label(value) {
        return ({tl:"Top left",tr:"Top right",bl:"Bottom left",br:"Bottom right",off:"Off",wifi:"Wi-Fi",
                 overview:"Mission Control",control:"Control Center",desktop:"Show Desktop",full:"Full screen",
                 record:"Screen recording",settings:"System Settings",silent:"No badge",hidden:"Hide in Cove"})[value] ||
                 (value ? value.charAt(0).toUpperCase()+value.slice(1) : "")
    }
    spacing: 9
    component Note: Ui.Ink {
        width: studio.width-16; x: 8; color: studio.prefs.muted
        wrapMode: Text.Wrap; font.pixelSize: 12
    }
    component RowBox: Rectangle {
        property string title
        width: studio.width; height: 43; radius: 11; color: studio.prefs.group
        Ui.Ink { x: 12; height: parent.height; width: parent.width*.44; text: parent.title; color: studio.prefs.ink }
    }
    component Toggle: Switch {
        id: toggle
        Accessible.name: parent.title
        width: 58; height: parent.height
        indicator: Rectangle {
            anchors.centerIn: parent; width: 37; height: 19; radius: 10
            color: toggle.checked ? studio.prefs.accent : studio.prefs.track
            border.width: toggle.visualFocus ? 2 : 0; border.color: studio.prefs.ink
            Rectangle {
                x: toggle.checked ? 18 : 2; y: 2; width: 17; height: 15; radius: 8
                color: "white"; border.color: "#1b000000"
                Behavior on x { NumberAnimation { duration: studio.config.reduceMotion ? 0 : studio.prefs.motion; easing.type: Easing.OutCubic } }
            }
        }
    }
    component Field: TextField {
        color: studio.prefs.ink; placeholderTextColor: studio.prefs.muted
        selectByMouse: true; height: 32; font.pixelSize: 13
        background: Rectangle { radius: 8; color: studio.prefs.group; border.color: parent.activeFocus ? studio.prefs.accent : studio.prefs.line }
    }
    component Pick: RowBox {
        id: pick
        property var options
        property string key
        property string entry
        property var fallback: options[0]
        ComboBox {
            anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
            width: parent.width*.5; model: pick.options.map(studio.label)
            currentIndex: pick.options.indexOf(studio.config[pick.key]?.[pick.entry] ?? pick.fallback)
            onActivated: i=>studio.prefs.customizeEntry(pick.key,pick.entry,pick.options[i])
        }
    }
    Flow {
        width: parent.width; spacing: 5; visible: !studio.diagnostics
        Repeater {
            model: ["Dock","Glass","Apps","Desktops","Widgets","Menu Bar","Shortcuts"]
            Ui.CoveButton {
                required property int index
                required property string modelData
                text: modelData; radius: 12; height: 28
                fill: index===studio.tab ? studio.prefs.accent : studio.prefs.group
                ink: index===studio.tab ? studio.prefs.accentText : studio.prefs.ink
                onClicked: studio.tab=index
            }
        }
    }
    Item {
        width: parent.width; height: 122
        visible: !studio.diagnostics && studio.tab<=1
        Image { anchors.fill: parent; source: studio.prefs.image; fillMode: Image.PreserveAspectCrop; sourceSize.width: 720; asynchronous: true; clip: true }
        Ui.DockGlass {
            anchors.centerIn: parent; width: Math.min(256,parent.width-10); height: 66
            dark: studio.prefs.dark; tint: (studio.config.dockGlass ?? studio.prefs.glass*100)/100
            solid: !!studio.config.solid || !!studio.config.contrast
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
    Repeater {
        model: studio.diagnostics ? [] : ([
            [["recentApps","Show recent applications",false],["attention","Bounce for attention",true],["reduceMotion","Reduce motion",false],
             ["hideDelay","Hide delay",380,1500],["slideMs","Slide duration",170,500],["waveMs","Magnification duration",130,300],["motionMs","Minimize duration",265,600]],
            [["adaptive","Adapt to wallpaper",true],["solid","Reduce transparency",false],["contrast","Increase contrast",false],["presentation","Presentation mode",false],
             ["dockGlass","Dock density",Math.round(studio.prefs.glass*100),100],["panelGlass","Panel density",65,100],["widgetGlass","Widget density",76,100]],
            [],[],[["desktopFiles","Desktop files",false],["stacks","Group files into stacks",false]],
            [["collapseTray","New tray apps in drawer",false],["globalMenu","Application menus",false]]
        ])[studio.tab] || []
        RowBox {
            id: setting
            required property var modelData
            readonly property string key: modelData[0]
            readonly property var value: studio.config[key] ?? modelData[2]
            title: modelData[1]
            Toggle {
                visible: setting.modelData.length===3; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                checked: !!setting.value
                onToggled: studio.prefs.customize(setting.key,checked)
            }
            Slider {
                visible: setting.modelData.length===4
                x: parent.width*.47; width: Math.max(50,parent.width-x-80); anchors.verticalCenter: parent.verticalCenter
                value: Number(setting.value); to: setting.modelData[3] || 1; stepSize: 1
                onMoved: studio.prefs.customize(setting.key,Math.round(value))
                Accessible.name: setting.title
            }
            Ui.Ink {
                visible: setting.modelData.length===4; x: parent.width-72; height: parent.height; color: studio.prefs.muted
                text: setting.value+(setting.modelData[3]===100 ? "%" : " ms")
            }
        }
    }
    Note {
        visible: !studio.diagnostics && studio.tab===1
        text: qsTr("Presentation mode hides Cove window previews, titles, notifications and personal widgets. Turn it on before sharing. Other apps and native banners have separate controls.")
    }
    Repeater {
        model: !studio.diagnostics && studio.tab===1 ? [["accent","Settings accent"],["dockAccent","Dock tint"],["panelAccent","Control Center accent"]] : []
        RowBox {
            id: paint
            required property var modelData
            title: modelData[1]
            Field {
                x: parent.width*.51; y: 5; width: parent.width*.46
                placeholderText: "#RRGGBB"
                text: studio.config[paint.modelData[0]] || ""
                maximumLength: 7
                onTextEdited: if (!text || /^#[0-9a-f]{6}$/i.test(text)) studio.prefs.customize(paint.modelData[0],text)
            }
        }
    }
    Note {
        visible: !studio.diagnostics && studio.tab===2
        text: qsTr("Application menus require a single exported DBusMenu. Apps that draw their own title bars keep their controls. Right-click a Stage group to cycle its windows.")
    }
    Column {
        visible: !studio.diagnostics && studio.tab===2
        width: studio.width; spacing: 9
        Note { text: qsTr("Choose an application or enter its window class. Changes take effect after Apply.") }
        ComboBox {
            id: app
            width: parent.width; editable: true
            model: studio.tab===2 ? DesktopEntries.applications.values.map(a=>a.id).sort() : []
            onEditTextChanged: if (editText.length>200) editText=editText.slice(0,200)
            readonly property string key: editText.trim()
        }
        RowBox {
            title: qsTr("Stage Manager")
            Toggle { anchors.right: parent.right; checked: !!studio.config.stage; onToggled: studio.prefs.customize("stage",checked) }
        }
        RowBox {
            title: qsTr("Stage group")
            Field {
                x: parent.width*.45; width: parent.width*.52; y: 5; maximumLength: 48
                text: studio.config.groups?.[app.key] || ""
                placeholderText: qsTr("Group name")
                onTextEdited: studio.prefs.customizeEntry("groups",app.key,text)
            }
        }
        Pick {
            title: qsTr("Notifications"); key: "notices"; entry: app.key
            options: ["default","silent","private","hidden"]
        }
        Note { text: qsTr("Silent hides Dock badges. Private conceals details in Notification Center. Hidden removes both. Omarchy still delivers alerts.") }
        Pick {
            title: qsTr("New window position"); key: "rules"; entry: app.key
            options: ["off","left","right","tl","tr","bl","br","zoom","full"]
        }
        RowBox {
            title: qsTr("Desktop · 0 for any")
            SpinBox {
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                editable: true; from: 0; to: 9999; value: studio.config.assign?.[app.key] || 0
                onValueModified: studio.prefs.customizeEntry("assign",app.key,value || null)
            }
        }
        RowBox {
            title: qsTr("Custom icon")
            Row {
                anchors.right: parent.right; anchors.rightMargin: 8; y: 8; spacing: 6
                Image { width: 28; height: 28; source: studio.config.icons?.[app.key] ? "file://"+studio.config.icons[app.key] : ""; sourceSize.width: 56 }
                Ui.CoveButton { text: qsTr("Choose…"); enabled: !!app.key; fill: studio.prefs.track; onClicked: chooser.pick("icons",app.key) }
                Ui.CoveButton { text: qsTr("Reset"); onClicked: studio.prefs.customizeEntry("icons",app.key,null) }
            }
        }
    }
    Column {
        visible: !studio.diagnostics && studio.tab===3
        width: studio.width; spacing: 8
        RowBox {
            title: qsTr("Desktop")
            SpinBox { id: desktop; from: 1; to: 9999; editable: true; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter }
        }
        RowBox {
            title: qsTr("Name")
            Field {
                x: parent.width*.45; width: parent.width*.52; y: 5; maximumLength: 48
                text: studio.config.names?.[desktop.value] || ""
                placeholderText: qsTr("Desktop %1").arg(desktop.value)
                onEditingFinished: studio.prefs.customizeEntry("names",String(desktop.value),text.trim())
            }
        }
        Repeater {
            model: [["walls",String(desktop.value),"Wallpaper"],["pair","day","Light appearance"],["pair","night","Dark appearance"]]
            RowBox {
                id: paper
                required property var modelData
                title: modelData[2]
                Row {
                    anchors.right: parent.right; anchors.rightMargin: 8; y: 8; spacing: 5
                    Image {
                        width: 43; height: 27; sourceSize.width: 96; fillMode: Image.PreserveAspectCrop; clip: true
                        readonly property string file: studio.config[paper.modelData[0]]?.[paper.modelData[1]] || ""
                        source: file ? "file://"+file : ""
                    }
                    Ui.CoveButton { text: qsTr("Choose…"); fill: studio.prefs.track; onClicked: chooser.pick(paper.modelData[0],paper.modelData[1]) }
                    Ui.CoveButton { text: qsTr("Clear"); onClicked: studio.prefs.customizeEntry(paper.modelData[0],paper.modelData[1],null) }
                }
            }
        }
        Note { text: qsTr("Desktop wallpaper takes priority over the light and dark pair. Enable automatic appearance for scheduled changes.") }
        RowBox {
            title: qsTr("Hot Corners")
            Toggle { anchors.right: parent.right; checked: studio.prefs.hotCorner; onToggled: studio.prefs.hotCorner=checked }
        }
        Repeater {
            model: [["tl","Top left"],["tr","Top right"],["bl","Bottom left"],["br","Bottom right"]]
            Pick {
                required property var modelData
                key: "corners"; entry: modelData[0]; title: modelData[1]
                options: ["off","overview","apps","desktop","settings","control"]
                fallback: entry==="tl" ? "overview" : "off"; enabled: studio.prefs.hotCorner
            }
        }
    }
    Column {
        visible: !studio.diagnostics && studio.tab===4; width: parent.width; spacing: 8
        RowBox {
            title: qsTr("Desktop widgets")
            Toggle { anchors.right: parent.right; checked: studio.prefs.desktopWidgets; onToggled: studio.prefs.desktopWidgets=checked }
        }
        Note { text: qsTr("Drag the top handle to move a widget. Resize from the lower right. Weather uses Omarchy’s configured provider.") }
        Flow {
            width: parent.width; spacing: 8
            Repeater {
                model: [["calendarWidget","Calendar"],["mediaWidget","Now Playing"],["weatherWidget","Weather"],["clockWidget","Clock"],["batteryWidget","Battery"],["resources","Activity"],["agenda","Up Next"]]
                Ui.CoveButton {
                    id: choice
                    required property var modelData
                    required property int index
                    readonly property string key: modelData[0]
                    readonly property bool chosen: key==="weatherWidget" ? studio.prefs.weatherWidget : studio.config[key] ?? index<2
                    width: Math.floor((studio.width-18)/3); height: 68; radius: 16
                    text: (chosen ? "✓  " : "+  ")+modelData[1]
                    ink: chosen ? studio.prefs.accentText : studio.prefs.ink
                    fill: chosen ? studio.prefs.accent : studio.prefs.group
                    onClicked: {
                        if (!chosen) studio.prefs.desktopWidgets=true
                        if (key==="weatherWidget") studio.prefs.weatherWidget=!chosen
                        else studio.prefs.customize(key,!chosen)
                    }
                }
            }
        }
        Ui.CoveButton { text: qsTr("Reset widget positions"); fill: studio.prefs.group; onClicked: studio.prefs.customize("positions",{}) }
        Note { text: qsTr("Up Next shows reminders and local .ics calendars in ~/.config/omarchy/cove/calendars. Select a desktop file and press Space for Quick Look.") }
    }
    Column {
        visible: !studio.diagnostics && studio.tab===5; width: parent.width; spacing: 8
        Note { text: qsTr("Order, pin and hide icons in System Settings → Menu Bar. Choose a Control Center shortcut below to replace it or swap its position.") }
        Repeater {
            model: 6
            RowBox {
                id: shortcut
                required property int index
                title: qsTr("Shortcut %1").arg(index+1)
                readonly property var tools: studio.config.tools || ["record","reminder","clipboard","energy","appearance","settings"]
                ComboBox {
                    anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width*.5
                    readonly property var choices: ["record","reminder","clipboard","energy","appearance","settings","wifi","bluetooth","display","sound"]
                    model: choices.map(studio.label)
                    currentIndex: choices.indexOf(shortcut.tools[shortcut.index])
                    onActivated: i=>{
                        const list=shortcut.tools.slice(), old=list.indexOf(choices[i])
                        if (old>=0) list[old]=list[shortcut.index]
                        list[shortcut.index]=choices[i]
                        studio.prefs.customize("tools",list)
                    }
                }
            }
        }
    }
    Column {
        visible: !studio.diagnostics && studio.tab===6; width: parent.width; spacing: 9
        Note { text: qsTr("Choose an unused Super + Shift shortcut. Apply checks existing Hyprland bindings. Command + Space remains assigned to Omarchy.") }
        Repeater {
            model: [["overview","Mission Control"],["apps","Apps"],["desktop","Show Desktop"],["control","Control Center"]]
            Pick {
                required property var modelData
                key: "shortcuts"; entry: modelData[0]; title: modelData[1]
                options: ["off","F1","F2","F3","F4","F5","F6","F7","F8","F9","F10","F11","F12"]
            }
        }
        Note {
            color: "#ea7545"
            text: qsTr("Two actions share the same shortcut.")
            visible: {
                const keys=Object.values(studio.config.shortcuts || {}).filter(k=>k!=="off")
                return new Set(keys).size!==keys.length
            }
        }
    }
    Column {
        visible: studio.diagnostics; width: parent.width; spacing: 9
        Ui.Ink { text: qsTr("Cove 0.22 beta   ·   System status"); font.pixelSize: 17; font.weight: Font.DemiBold }
        Process {
            id: probe
            property var rows: []
            readonly property string adapter: decodeURIComponent(Qt.resolvedUrl("cove.py").toString().replace(/^(file|qs):\/\//,""))
            readonly property bool conflict: rows.some(row=>row[2]==="conflict")
            command: ["python3","-B",probe.adapter,"diagnostics"]
            running: studio.diagnostics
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
        Repeater {
            model: probe.rows
            RowBox {
                required property var modelData
                title: modelData[0]; height: Math.max(43,info.implicitHeight+12)
                Ui.Ink {
                    id: info; x: parent.width*.44; width: parent.width-x-12; anchors.verticalCenter: parent.verticalCenter
                    text: parent.modelData[1]; color: studio.prefs.muted; wrapMode: Text.Wrap
                }
            }
        }
        Repeater {
            model: studio.diagnostics ? Quickshell.screens : []
            RowBox {
                required property var modelData
                title: modelData.name
                Ui.Ink {
                    x: parent.width*.44; height: parent.height; color: studio.prefs.muted
                    text: parent.modelData.width+" × "+parent.modelData.height+"    "+Math.round(parent.modelData.devicePixelRatio*100)+"%"
                }
            }
        }
        Note {
            visible: probe.conflict
            text: qsTr("A user font index can hide system fonts in other apps. Repair moves this index and its links to a private backup and keeps your fonts and preferences.")
        }
        Row {
            spacing: 10
            Ui.CoveButton {
                text: probe.running ? qsTr("Checking…") : qsTr("Run checks again")
                fill: studio.prefs.group; enabled: !probe.running && !repair.running; onClicked: probe.running=true
            }
            Ui.CoveButton {
                visible: probe.conflict
                text: qsTr("Back up and repair")
                fill: studio.prefs.group; enabled: !probe.running && !repair.running && !studio.pending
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
        Row {
            spacing: 8
            Ui.CoveButton {
                text: qsTr("Preview safe report")
                fill: studio.prefs.group
                enabled: !report.running && !probe.running
                onClicked: { preview.text=""; report.message=""; report.running=true }
            }
            Ui.CoveButton {
                visible: !!preview.text
                text: qsTr("Copy report"); fill: studio.prefs.group
                onClicked: { preview.selectAll(); preview.copy(); preview.deselect(); report.message=qsTr("Copied") }
            }
            Ui.Ink { text: report.message; color: studio.prefs.muted; height: 25 }
        }
        TextEdit {
            id: preview
            textFormat: TextEdit.PlainText
            width: parent.width; readOnly: true; selectByMouse: true
            visible: !!text; color: studio.prefs.ink; font.pixelSize: 13
            Accessible.name: qsTr("Diagnostic report preview")
        }
        Note { text: qsTr("The report contains versions and check results only. Review it before copying. Nothing is sent automatically.") }
        Note { visible: text.length>0; text: repair.message; wrapMode: Text.WrapAnywhere; textFormat: Text.PlainText }
        Note { text: qsTr("Memory includes the entire Omarchy shell. Activity graphs sample every three seconds while enabled.") }
        Ui.Ink { text: qsTr("Backups & recovery"); font.weight: Font.DemiBold; font.pixelSize: 16 }
        Note { text: qsTr("Export applied Cove settings to a new JSON file. Import opens a draft for review. Wallpapers and icons stay on this computer. Use General to undo a saved change.") }
        Row {
            spacing: 10
            Ui.CoveButton { text: qsTr("Export…"); fill: studio.prefs.group; enabled: !studio.pending; onClicked: transfer.pick(true) }
            Ui.CoveButton { text: qsTr("Import…"); fill: studio.prefs.group; enabled: !studio.pending; onClicked: transfer.pick(false) }
        }
        Ui.CoveButton {
            text: qsTr("Return to Omarchy…"); fill: studio.prefs.group; enabled: !studio.pending
            onClicked: Quickshell.execDetached(["quickshell","-p",decodeURIComponent(Qt.resolvedUrl("Welcome.qml").toString().replace(/^(file|qs):\/\//,""))])
        }
        Note { text: qsTr("Review the saved desktop before restoring. If the shell cannot load, use this command from a terminal in your Hyprland session, then restart the shell.") }
        TextEdit {
            width: parent.width; readOnly: true; selectByMouse: true; wrapMode: TextEdit.WrapAnywhere
            text: "python3 -B ~/.config/omarchy/plugins/vahid.cove/cove.py recover"; color: studio.prefs.ink
        }
        FileDialog {
            id: transfer
            function pick(save) { fileMode=save ? FileDialog.SaveFile : FileDialog.OpenFile; open() }
            nameFilters: ["Cove settings (*.json)"]; defaultSuffix: "json"
            onAccepted: studio.request(fileMode===FileDialog.SaveFile ? "export" : "import",{path:decodeURIComponent(selectedFile.toString().slice(7))})
        }
    }
    FileDialog {
        id: chooser
        property string key
        property string entry
        function pick(k,e) { key=k; entry=e; open() }
        nameFilters: ["Images (*.jpg *.jpeg *.png *.webp *.svg *.bmp)"]
        onAccepted: studio.prefs.customizeEntry(key,entry,decodeURIComponent(selectedFile.toString().slice(7)))
    }
}
