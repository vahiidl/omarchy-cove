pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import "ui/MenuModel.js" as Menu
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import "ui/WindowModel.js" as Windows
import "ui/Clock.js" as Clock
import "ui/NoticeTargets.js" as NoticeTargets
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui" as CoveUi
import "ui/AppIcon.js" as Icons

BarWidget {
    id: root
    moduleName: "vahid.cove"
    Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
    readonly property bool gear: setting("control", "") === "settings"
    readonly property bool drawer: setting("control","")==="drawer"
    readonly property bool overflow: setting("control","")==="overflow"
    readonly property bool marksOnly: setting("control","")==="status"
    readonly property bool statusSlot: gear || drawer || overflow || marksOnly || setting("control","")==="icons"
    readonly property string sectionMode: drawer || overflow ? "drawer" : setting("leadingDrawer",false) ? "pinned" : "mixed"
    readonly property bool hostsDrawer: setting("control","")==="drawer" || (setting("control","")==="settings" && !setting("leadingDrawer",false))
    property var shelfItems: []
    property bool expanded: false
    property Item sectionHost: hostsDrawer ? deviceLoader.item?.widgetArea || null : null
    readonly property string sectionEdge: "end"
    property Item popupAnchor: null
    readonly property var trayItems: bridge.item?.available || []
    Loader {
        id: bridge
        active: root.statusSlot && root.setting("inlineTray",false) && !root.locked
        visible: false
        source: "StatusIcons.qml"
        onLoaded: item.bar=Qt.binding(()=>root.bar)
    }
    readonly property bool workspaces: setting("control","") === "workspaces"
    implicitWidth: workspaces ? strip.implicitWidth : statusSlot ? right.implicitWidth : app.implicitWidth
    implicitHeight: workspaces ? strip.implicitHeight : barSize
    // Keep Omarchy's own monitor mapping, scrolling, layout commands and IPC.
    // Its refresh broadcasts through the owning widget's scoped bar API.
    function refresh() { if (strip.item) strip.item.refresh() }
    Loader {
        id: strip
        active: root.workspaces
        source: "file:///usr/share/omarchy/shell/plugins/bar/widgets/Workspaces.qml"
        onLoaded: {
            item.moduleName=root.moduleName
            item.bar=Qt.binding(()=>root.bar)
            item.settings=Qt.binding(()=>root.setting("workspaceSettings",{}))
        }
    }
    // The host handles normal clicks and drags but propagates a double-click
    // to the empty bar underneath. Claim only that second click in our slot.
    MouseArea {
        anchors.fill: parent
        enabled: root.workspaces
        acceptedButtons: Qt.LeftButton
        onPressed: mouse=>mouse.accepted=false
        onDoubleClicked: mouse=>{
            mouse.accepted=true
            if (root.locked || !strip.item) return
            for (const target of root.bar?.clickTargets || []) {
                if (!target?.visible || !target.enabled || !target.pressable ||
                    !target.contains(target.mapFromItem(root,mouse.x,mouse.y))) continue
                for (let node=target; node; node=node.parent) {
                    if (node===strip.item) { target.triggerPress(mouse.button); return }
                }
            }
        }
    }
    WatchedFile { id: preferenceFile; path: !root.workspaces ? Quickshell.env("HOME")+"/.local/state/omarchy/cove/settings.json" : "" }
    readonly property var preferences: {
        try { return JSON.parse(preferenceFile.text) } catch(e) { return {} }
    }
    readonly property var studio: preferences.studio || ({})
    CaptureState {
        id: capture
        enabled: !root.workspaces && (!root.statusSlot || root.gear || root.setting("iconKeys",["c:clock"]).includes("c:clock"))
        locked: root.locked
        manual: !!root.studio.presentation
        onProtectedViewChanged: if (protectedView) { root.shelfItems=[]; root.showWindows=false; if (root.panel===2) root.panel=0 }
    }
    property bool opened: false
    property bool showWindows: false
    readonly property bool locked: !!bar && bar.sessionLocked
    readonly property var current: ToplevelManager.activeToplevel
    readonly property string activeName: {
        if (!current) return qsTr("Desktop")
        if (current.title === "Cove System Settings") return strings.t("System Settings")
        const id = String(current.appId || "").slice(0,100)
        const entry = DesktopEntries.heuristicLookup(id)
        return String(entry ? entry.name : id.split(".").pop() || qsTr("Desktop")).slice(0,40)
    }
    readonly property var desktops: Hyprland.workspaces.values.filter(w => w.id > 0).sort((a,b) => a.id-b.id)
    readonly property int nextSpace: {
        const first = 1 + 10*Math.floor(Math.max(0,(Hyprland.focusedWorkspace?.id || 1)-1)/10)
        for (let i=first; i<first+10; i++) if (!desktops.some(w => w.id === i)) return i
        return 0
    }
    readonly property bool needsSetup: !statusSlot && !workspaces && preferences.appearance===undefined
    function setup() {
        if (locked) return
        Quickshell.execDetached(["quickshell","-p",decodeURIComponent(Qt.resolvedUrl("Welcome.qml").toString().replace(/^(file|qs):\/\//,""))])
    }
    function settingsOwner() {
        if (gear || !bar || !bar.moduleWidgets) return root
        return bar.moduleWidgets(moduleName).find(item => item && item.gear) || root
    }
    function close() {
        panel = 0
        showWindows = false
        const owner = settingsOwner()
        if (!owner.locked) owner.requestSettingsClose()
        else owner.opened = false
    }
    function requestSettingsClose() {
        if (windowLoader.item) windowLoader.item.requestClose()
        else opened=false
    }
    function open() {
        const owner = settingsOwner()
        if (owner !== root) { owner.open(); return }
        if (!locked) {
            showWindows = false
            opened = true
            if (windowLoader.item) windowLoader.item.reveal()
        }
    }
    function toggle() {
        const owner=settingsOwner()
        if (owner.opened && owner.windowActive) close()
        else open()
    }
    readonly property bool windowActive: !!windowLoader.item?.client?.activated
    onLockedChanged: if (locked) { shelfItems=[]; expanded=false; close(); displayedPanel=0; retainWindows=false }
    // A single owner per bar watches compositor changes, including while
    // menus are closed. The first painted frame uses the cached blur state.
    property alias sharedBlur: panelBlur
    BlurState { id: panelBlur; enabled: root.gear && !!root.bar }
    function barBlur() {
        const owner=settingsOwner()
        return owner.gear ? owner.sharedBlur : null
    }

    property int pendingSection: -1
    function openSection(section) {
        const owner=settingsOwner()
        if (owner!==root) { owner.openSection(section); return }
        if (locked) return
        panel = 0
        pendingSection = section
        open()
        if (windowLoader.item) windowLoader.item.visitPending()
    }
    LazyLoader {
        active: root.gear
        ShellIpc {
            target: "coveSettings"
            function show(name: string): void {
                const sections = {dock:1,battery:15,wifi:10,bluetooth:11,displayIcon:12,soundIcon:13,checks:56}
                if (name==="control") root.showPanel(1)
                else if (name==="settings") root.openSection(7)
                else if (name === "calendar") root.showPanel(3)
                else if (typeof sections[name] === "number") root.openSection(sections[name])
            }
        }
    }
    property int panel: 0
    property int displayedPanel: 0
    property bool retainWindows: false
    onPanelChanged: if (panel) displayedPanel=panel
    onShowWindowsChanged: if (showWindows) retainWindows=true
    readonly property string noticeDir: Quickshell.env("HOME") + "/.local/state/omarchy/notifications/"
    readonly property bool seconds: setting("seconds",false)
    readonly property bool clockVisible: setting("clock",true)
    function showPanel(which,button=null) {
        popupAnchor=button || deviceLoader.item?.controlAnchor || root
        if (locked) return
        panel = panel === which ? 0 : which
    }
    function toggleFocus() {
        if (bar && !locked) bar.run("omarchy-toggle-notification-silencing")
    }
    Row {
        id: right
        visible: root.statusSlot
        height: root.barSize
        component BarSymbol: CoveUi.StatusGlyph {
            // The optical height occupies about three quarters of the artwork.
            height: Math.round(Style.bar.iconSize*4/3)
            width: Math.round(height*1.4)
        }
        component Mark: WidgetButton {
            id: mark
            required property string symbol
            property real level: 1
            property bool charging: false
            property string caption: ""
            bar: root.bar
            height: root.barSize
            fixedWidth: Style.bar.iconSlot + (symbol === "battery" ? Math.round(Style.bar.iconSize*.6) : 0) + (caption ? percent.implicitWidth + Style.space(4) : 0)
            hasVisualContent: true
            Row {
                anchors.centerIn: parent
                scale: mark.pressScale
                spacing: Style.space(4)
                CoveUi.Ink {
                    id: percent
                    visible: !!mark.caption
                    height: Style.space(20)
                    text: mark.caption
                    font.pixelSize: Style.space(12)
                    font.weight: Font.Medium
                    color: mark.foreground
                }
                BarSymbol {
                    symbol: mark.symbol; ink: mark.foreground
                    level: mark.level; charging: mark.charging
                }
            }
        }
        Loader {
            active: root.statusSlot && !root.locked && !!root.setting("statusItems",[]).length
            source: "StatusBar.qml"
            onLoaded: item.host=root
        }
        Loader {
            id: deviceLoader
            active: root.statusSlot && !root.marksOnly && !root.locked
            sourceComponent: Row {
                id: devices
                property alias widgetArea: external
                property Item controlAnchor: null
                spacing: 0
                readonly property var battery: UPower.displayDevice
                readonly property var links: Networking.devices?.values || []
                readonly property bool wired: links.some(d=>d.type===DeviceType.Wired && d.connected)
                readonly property var wireless: links.find(d=>d.type===DeviceType.Wifi && d.connected)
                readonly property var network: wireless?.networks?.values.find(n=>n.connected)
                readonly property var sink: root.setting("soundIcon",false) ? Pipewire.defaultAudioSink : null
                readonly property var adapter: Bluetooth.defaultAdapter
                function show(key, enabled, active) {
                    return root.setting(key,enabled) && (!root.setting(key+"Active",false) || active)
                }
                PwObjectTracker { objects: devices.sink ? [devices.sink] : [] }
                Component { id: settingsMark
        Mark {
            visible: root.setting("settingsIcon",true)
            symbol: "settings"
            tooltipText: strings.t("System Settings")
            onPressed: if (!root.locked) root.toggle()
        }

                }
                Component { id: bluetoothMark
                Mark {
                    visible: !!devices.adapter && devices.show("bluetooth",false,Bluetooth.devices.values.some(d=>d.connected))
                    symbol: "bluetooth"
                    level: devices.adapter?.enabled ? 1 : 0
                    tooltipText: level ? qsTr("Bluetooth on") : qsTr("Bluetooth off")
                    onPressed: root.openSection(11)
                }
                }
                Component { id: displayIconMark
                Mark {
                    visible: devices.show("displayIcon",false,Quickshell.screens.length>1)
                    symbol: "display"
                    tooltipText: qsTr("Displays")
                    onPressed: root.openSection(12)
                }
                }
                Component { id: soundIconMark
                Mark {
                    visible: devices.show("soundIcon",false,!!devices.sink && Pipewire.linkGroups.values.some(l=>l.target===devices.sink && l.state===PwLinkState.Active))
                    symbol: "sound"
                    level: devices.sink?.audio && !devices.sink.audio.muted ? devices.sink.audio.volume : 0
                    tooltipText: !devices.sink?.audio ? qsTr("No output device") : devices.sink.audio.muted ?
                        strings.t("Muted") : qsTr("Volume %1%").arg(Commons.I18n.formatNumber(Math.round(level*100)))
                    onPressed: root.openSection(13)
                }
                }
                Component { id: batteryMark
                Mark {
                    visible: !!devices.battery?.isPresent && devices.show("battery",true,charging || level<.2)
                    symbol: "battery"
                    level: devices.battery?.percentage || 0
                    charging: devices.battery?.state === UPowerDeviceState.Charging
                    readonly property string amount: qsTr("%1%").arg(Commons.I18n.formatNumber(Math.round(level*100)))
                    caption: root.setting("percentage",false) ? amount : ""
                    tooltipText: (charging ? qsTr("Charging · %1") : qsTr("Battery · %1")).arg(amount)
                    onPressed: root.openSection(15)
                }
                }
                Component { id: wifiMark
                Mark {
                    visible: devices.show("wifi",false,devices.wired || !!devices.wireless)
                    symbol: devices.wired ? "wired" : "wifi"
                    level: devices.wireless ? devices.network?.signalStrength || 1 : Networking.wifiEnabled ? 0 : -1
                    tooltipText: devices.wired ? qsTr("Ethernet") : devices.wireless ? qsTr("Wi-Fi connected") :
                        Networking.wifiEnabled ? qsTr("Wi-Fi disconnected") : qsTr("Wi-Fi off")
                    onPressed: root.openSection(10)
                }
                }
                Component { id: controlMark
        Mark {
            id: controls
            Component.onCompleted: devices.controlAnchor=controls
            symbol: "controls"
            readonly property bool recording: capture.recording
            tooltipText: recording ? qsTr("Control Center · Screen recording") : capture.protectedView ? qsTr("Control Center · Presentation privacy") : strings.t("Control Center")
            Rectangle {
                visible: capture.protectedView
                anchors.right: parent.right; anchors.top: parent.top
                anchors.topMargin: 3
                width: 7; height: 7; radius: 4; color: controls.recording ? "#ff453a" : "#ae8cff"
            }
            onPressed: root.showPanel(1,controls)
        }
                }
                Component { id: timeMark
        WidgetButton {
            id: clockLabel
            bar: root.bar
            visible: root.clockVisible
            height: root.barSize
            property date now: new Date()
            hasVisualContent: true
            fixedWidth: timeText.implicitWidth + Style.space(16)
            CoveUi.Ink {
                id: timeText
                font.features: ({tnum:1})
                anchors.centerIn: parent
                text: Clock.format(clockLabel.now,Qt.locale(Commons.I18n.formatLocale),
                                   root.setting("dateVisible",true),root.setting("time24",false),root.seconds)
                font.pixelSize: Style.space(13)
                font.weight: Font.Medium
                font.letterSpacing: -0.15
                color: clockLabel.foreground
            }
            fontFamily: "Adwaita Sans"
            fontSize: Style.space(13)
            centerFigures: false
            tooltipText: qsTr("Notifications • Right-click for calendar")
            onPressed: button => {
                if (button === Qt.RightButton) root.showPanel(3,clockLabel)
                else root.showPanel(2,clockLabel)
            }
            onVisibleChanged: if (visible) now = new Date()
            Timer {
                id: tick
                interval: {
                    const period = root.seconds ? 1000 : 60000
                    return period - clockLabel.now.getTime() % period + 5
                }
                running: root.statusSlot && root.clockVisible
                repeat: true
                onTriggered: clockLabel.now = new Date()
            }
        }
                }
                Component {
                    id: trayMark
                    Item {
                        id: icon
                        readonly property var client: parent?.record?.item || null
                        implicitWidth: Style.bar.iconSlot
                        implicitHeight: root.barSize
                        Accessible.role: Accessible.Button
                        Accessible.name: client ? bridge.item.trayTooltip(client) : ""
                        Accessible.onPressAction: activate(Qt.LeftButton,midpoint())
                        function midpoint() { return {x:width/2,y:height/2} }
                        function activate(button,point) {
                            if (!client || root.locked || !bridge.item) return
                            if (button===Qt.MiddleButton) client.secondaryActivate()
                            else if (button===Qt.RightButton || client.onlyMenu) bridge.item.openTrayMenu(client,icon,point)
                            else client.activate()
                        }
                        Image {
                            id: picture
                            anchors.centerIn: parent
                            width: Style.bar.iconSize; height: width
                            sourceSize: Qt.size(width*2,height*2)
                            source: icon.client?.icon || ""
                            fillMode: Image.PreserveAspectFit
                            smooth: true; asynchronous: true
                            layer.enabled: !!icon.client && !!bridge.item?.iconIsSymbolic(icon.client.icon)
                            layer.effect: MultiEffect { colorization: 1; colorizationColor: root.bar?.barForeground || Commons.Color.foreground }
                        }
                        CoveUi.Ink {
                            visible: picture.status===Image.Error || picture.status===Image.Null
                            anchors.centerIn: parent; text: String(icon.client?.id || "?").slice(0,1).toUpperCase()
                            color: root.bar?.barForeground || Commons.Color.foreground
                            font.pixelSize: Style.bar.iconSize
                            font.weight: Font.DemiBold
                        }
                        MouseArea {
                            anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                            onEntered: if (root.bar && icon.client) root.bar.showTooltip(icon,bridge.item.trayTooltip(icon.client))
                            onExited: if (root.bar) root.bar.hideTooltip(icon)
                            onClicked: mouse=>icon.activate(mouse.button,mouse)
                            onDoubleClicked: mouse=>{
                                if (mouse.button===Qt.LeftButton && icon.client && bridge.item?.repeatActivation(icon.client)) icon.activate(mouse.button,mouse)
                            }
                            onWheel: wheel=>{ if (icon.client) icon.client.scroll(wheel.angleDelta.y || wheel.angleDelta.x,!wheel.angleDelta.y) }
                        }
                    }
                }
                readonly property var rows: Menu.entries(root.studio,root.setting("iconKeys",null),
                    root.gear || root.drawer,root.trayItems,root.setting("compactStatus",false),root.sectionMode)
                readonly property bool hasDrawer: root.hostsDrawer && (root.setting("drawerWidgets",false) ||
                    rows.some(row=>row.state==="drawer") || external.implicitWidth>0)
                onHasDrawerChanged: if (!hasDrawer) root.expanded=false
                WidgetButton {
                    id: reveal
                    visible: devices.hasDrawer
                    bar: root.bar; fixedWidth: Style.bar.iconSlot; height: root.barSize
                    hasVisualContent: true
                    Accessible.role: Accessible.Button
                    Accessible.name: tooltipText
                    Accessible.onPressAction: triggerPress(Qt.LeftButton)
                    BarSymbol {
                        anchors.centerIn: parent
                        symbol: "expand"
                        rotation: root.expanded ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: root.studio.reduceMotion ? 0 : Style.duration(150); easing.type: Easing.OutCubic } }
                        ink: reveal.foreground
                        scale: reveal.pressScale
                    }
                    tooltipText: root.expanded ? qsTr("Collapse menu bar") : qsTr("Show unpinned icons")
                    onPressed: button=>{
                        if (button===Qt.RightButton) root.openSection(2)
                        else root.expanded=!root.expanded
                    }
                }
                Item {
                    id: unfolding
                    // Give every mark its final geometry on the first frame.
                    // Keep the native section mounted and warm when collapsed.
                    visible: devices.hasDrawer
                    enabled: root.expanded
                    width: root.expanded ? contents.implicitWidth : 0
                    height: root.barSize
                    clip: true
                    opacity: root.expanded ? 1 : 0
                    Row {
                        id: contents
                        anchors.right: parent.right
                        Item {
                            id: external
                            implicitWidth: childrenRect.width
                            implicitHeight: childrenRect.height
                        }
                        Repeater {
                            model: devices.rows.filter(row=>row.state==="drawer" && !root.overflow)
                            MarkLoader {}
                        }
                    }
                }
                Repeater {
                    model: devices.rows.filter(row=>row.state!=="drawer" || root.overflow)
                    MarkLoader {}
                }
                component MarkLoader: Loader {
                        required property var modelData
                        readonly property var record: modelData
                        readonly property string key: record.key.slice(2)
                        sourceComponent: record.item ? trayMark :
                            ({settings:settingsMark,bluetooth:bluetoothMark,displayIcon:displayIconMark,soundIcon:soundIconMark,battery:batteryMark,wifi:wifiMark,controls:controlMark,clock:timeMark})[key] || null
                        width: item?.visible ? item.implicitWidth : 0
                }
            }
        }
    }
    QtObject {
        id: panelOwner
        function close() { root.panel = 0 }
    }
    LazyLoader {
        active: !!root.displayedPanel && !root.locked && !!root.bar
        PanelHost {
            studio: root.studio
            id: flyout
            reflection: root.preferences.wallColor || "transparent"
            blurSource: root.barBlur()
            onDismissed: if (!root.panel) root.displayedPanel=0
            anchorItem: root.popupAnchor || root
            bar: root.bar
            owner: panelOwner
            open: root.panel !== 0
            padding: 12
            contentWidth: root.displayedPanel === 1 ? 368 : 395
            contentHeight: holder.needed
            page: Item {
                id: holder
                anchors.fill: parent
                readonly property real needed: page.item ? (root.displayedPanel === 2 ? page.item.preferred : page.item.implicitHeight) : 216
                WatchedFile { id: quietState; path: root.noticeDir+"quiet.json" }
                readonly property bool quiet: {
                    try { return JSON.parse(quietState.text).dnd === true } catch (e) { return false }
                }
                Loader {
                    id: page
                    anchors.fill: parent
                    sourceComponent: !root.displayedPanel ? null : root.displayedPanel === 1 ? controlPage : root.displayedPanel === 3 ? calendarPage : noticePage
                }
                Component {
                    id: calendarPage
                    CoveUi.CalendarCard { ink: Commons.Color.popups.text }
                }
                Component {
                    id: controlPage
                    ControlCenter {
                        catalog: strings
                        studio: root.studio
                        protectedView: capture.protectedView
                        recorder: capture
                        shelf: root.shelfItems
                        onShelfChangedByUser: items=>root.shelfItems=items
                        placements: root.setting("compactStatus",false) ? root.settings : null
                        ink: Commons.Color.popups.text
                        quiet: holder.quiet
                        onClosePanel: { root.panel=0; root.displayedPanel=0 }
                        onToggleFocus: root.toggleFocus()
                        onOpenSettings: section => root.openSection(section)
                    }
                }
                Component {
                    id: noticePage
                    CoveUi.NotificationCenter {
                        id: notices
                        motion: root.studio.reduceMotion ? 0 : Commons.Style.duration(150)
                        ink: Commons.Color.popups.text
                        quiet: holder.quiet
                        onFocusToggle: root.toggleFocus()
                        WatchedFile { id: liveFile; path: capture.protectedView ? "" : root.noticeDir+"live.json" }
                        WatchedFile { id: logFile; path: !capture.protectedView && notices.choices.noticeHistory===true ? root.noticeDir+"history.json" : "" }
                        FileView {
                            id: dismissed
                            path: Quickshell.env("HOME") + "/.local/state/omarchy/cove/dismissed.json"
                            printErrors: false
                            blockAllReads: true
                            blockWrites: true
                        }
                        live: capture.protectedView ? "" : liveFile.text
                        protectedView: capture.protectedView
                        readonly property var choices: root.preferences
                        policies: root.studio.notices || ({})
                        onManage: { root.panel=0; Quickshell.execDetached(["omarchy-shell","notifications","keyboard"]) }
                        onOpenLatest: { root.panel=0; Quickshell.execDetached(["omarchy-shell","notifications","invokeLast"]) }
                        onOpenCard: target=>{
                            if (capture.protectedView || root.locked || root.panel!==2) return
                            if (target.kind==="checks") {
                                root.panel=0
                                root.openSection(56)
                                return
                            }
                            if (target.kind==="url" && Qt.openUrlExternally(target.url)) {
                                root.panel=0
                                return
                            }
                            if (target.kind==="screenshot") {
                                Quickshell.execDetached(["xdg-open",target.path])
                                root.panel=0
                                return
                            }
                            if (target.kind==="sender") {
                                const win=NoticeTargets.senderWindow(target,Hyprland.toplevels.values)
                                if (win) { root.panel=0; win.activate(); return }
                            }
                            notices.unavailableId=target.id
                        }
                        onDiagnose: pid=>{
                            if (capture.protectedView || root.locked || !/^[1-9][0-9]{0,7}$/.test(pid)) return
                            root.panel=0
                            Quickshell.execDetached(["omarchy-agent-crash",pid])
                        }
                        showBody: choices.noticeBodies===true
                        history: capture.protectedView || choices.noticeHistory!==true ? "" : logFile.text
                        hidden: {
                            try {
                                const ids = JSON.parse(dismissed.text())
                                return Array.isArray(ids) ? ids.slice(0,250) : []
                            } catch (e) { return [] }
                        }
                        resolveIcon: name => name ? Icons.resolve(name) || Quickshell.iconPath(name,true) : ""
                        onRestore: ids => {
                            hidden=hidden.filter(id=>!ids.includes(id))
                            dismissed.setText(JSON.stringify(hidden))
                        }
                        onDismiss: ids => {
                            hidden = ids.concat(hidden).slice(0,250)
                            dismissed.setText(JSON.stringify(hidden))
                        }
                    }
                }
            }
        }
    }
    WidgetButton {
        id: app
        visible: !root.statusSlot && !root.workspaces && !root.vertical
        bar: root.bar
        height: root.barSize
        fixedWidth: Math.min(196,appName.implicitWidth + Style.space(20))
        hasVisualContent: true
        tooltipText: root.needsSetup ? qsTr("Preview Cove and check this desktop") : qsTr("Open windows")
        onPressed: {
            if (root.needsSetup) root.setup()
            else if (!root.locked) root.showWindows = !root.showWindows
        }
        CoveUi.Ink {
            id: appName
            anchors.centerIn: parent
            width: Math.min(176,implicitWidth)
            text: root.needsSetup ? qsTr("Set up Cove") : root.activeName
            font.weight: Font.Bold
            font.letterSpacing: -0.2
            font.pixelSize: Style.space(13)
            color: app.foreground
        }
    }

    QtObject {
        id: menuOwner
        function close() { root.showWindows = false }
    }
    LazyLoader {
        active: root.retainWindows && !root.locked && !!root.bar
        PanelHost {
            studio: root.studio
            anchorItem: app
            blurSource: root.barBlur()
            onDismissed: if (!root.showWindows) root.retainWindows=false
            bar: root.bar
            owner: menuOwner
            open: root.showWindows
            contentWidth: 324
            contentHeight: list.height
            page: Column {
                id: list
                width: parent.width
                component Entry: CoveUi.CoveButton {
                    id: entry
                    width: list.width
                    height: Style.space(29)
                    contentItem: CoveUi.Ink {
                        leftPadding: 8
                        text: entry.text
                        color: Commons.Color.popups.text
                        font.pixelSize: Style.space(13)
                    }
                }
                property var commands: []
                property var trail: []
                property string identity: ""
                readonly property int pid: Hyprland.activeToplevel?.lastIpcObject?.pid || 0
                function loadMenu(id,invoke,label="") {
                    if (capture.protectedView || !root.studio.globalMenu || !pid || root.locked || query.running) return
                    const args=["python3","-B",decodeURIComponent(Qt.resolvedUrl("appmenu.py").toString().replace(/^(file|qs):\/\//,"")),String(pid),invoke ? "click" : "list",String(id),identity,label]
                    if (invoke) {
                        Quickshell.execDetached(args)
                        root.showWindows=false
                    } else {
                        query.requestPid=pid
                        query.command=args
                        query.running=true
                    }
                }
                Component.onCompleted: loadMenu(0,false)
                onPidChanged: if (identity || query?.running) root.showWindows=false
                Process {
                    id: query
                    property int requestPid: 0
                    stdout: StdioCollector {
                        onStreamFinished: {
                            try {
                                if (query.requestPid!==list.pid || capture.protectedView) return
                                const state=JSON.parse(text)
                                list.commands=state.items || []
                                list.identity=state.identity || ""
                            } catch(e) { list.commands=[] }
                        }
                    }
                }
                Entry {
                    enabled: !query.running
                    visible: list.trail.length>0
                    text: strings.t("‹  Back")
                    onClicked: {
                        list.trail=list.trail.slice(0,-1)
                        list.loadMenu(list.trail[list.trail.length-1] || 0,false)
                    }
                }
                ListView {
                    visible: list.commands.length>0
                    width: list.width; height: Math.min(196,contentHeight)
                    clip: true; model: list.commands
                    delegate: Entry {
                        required property var modelData
                        enabled: modelData.enabled && !query.running
                        text: (modelData.submenu ? "›   " : modelData.mark)+modelData.label+(modelData.shortcut ? "    "+modelData.shortcut : "")
                        onClicked: {
                            if (modelData.submenu) list.trail=list.trail.concat(modelData.id)
                            list.loadMenu(modelData.id,!modelData.submenu,modelData.label)
                        }
                    }
                }
                Entry {
                    text: strings.t("Mission Control")
                    onClicked: { root.showWindows=false; root.bar.run("omarchy-shell coveDesktop overview") }
                }
                Entry {
                    text: strings.t("New Desktop")
                    enabled: root.nextSpace > 0
                    onClicked: {
                        const id = root.nextSpace
                        if (id > 0) Hyprland.dispatch('hl.dsp.focus({ workspace = "' + id + '" })')
                        root.showWindows = false
                    }
                }
                Entry {
                    text: qsTr("Float Windows on This Desktop")
                    onClicked: {
                        root.bar.run("omarchy-hyprland-workspace-layout-toggle floating")
                        root.showWindows = false
                    }
                }
                Entry {
                    text: qsTr("Tile Windows on This Desktop")
                    onClicked: {
                        root.bar.run("omarchy-hyprland-workspace-layout-toggle dwindle")
                        root.showWindows = false
                    }
                }
                Rectangle { width: parent.width; height: 1; color: Commons.Color.popups.text; opacity: 0.2 }
                Flickable {
                    id: scroll
                    width: list.width
                    height: Math.min(items.height, Style.space(410))
                    contentHeight: items.height
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    Column {
                        id: items
                        width: scroll.width
                        Repeater {
                            model: root.desktops
                            Column {
                                id: group
                                required property var modelData
                                width: items.width
                                Entry {
                                    text: (group.modelData.focused ? "✓  " : "    ") + qsTr("Desktop %1").arg(group.modelData.id)
                                    onClicked: {
                                        group.modelData.activate()
                                        root.showWindows = false
                                    }
                                }
                                Repeater {
                                    model: group.modelData.toplevels.values.filter(w => w.wayland)
                                    Entry {
                                        required property var modelData
                                        text: "       " + String((!capture.protectedView && modelData.title) || modelData.wayland?.appId || "").slice(0,128)
                                        onClicked: {
                                            if (modelData.wayland) modelData.wayland.activate()
                                            root.showWindows = false
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                Rectangle { width: parent.width; height: 1; color: Commons.Color.popups.text; opacity: 0.2 }
                Entry { text: qsTr("Omarchy Menu…"); onClicked: { root.bar.run("omarchy-menu toggle"); root.showWindows = false } }
            }
        }
    }

    LazyLoader {
        id: windowLoader
        active: root.opened && !root.locked
        FloatingWindow {
            id: win
            readonly property var client: Windows.settingsClient(Hyprland.toplevels.values,Quickshell.processId,screen?.name)
            function reveal() {
                const target=Windows.selector(client)
                if (!target) { minimized=false; return }
                if (client.workspace?.name==="special:minimized") {
                    const ws=Hyprland.focusedMonitor?.activeWorkspace?.id
                    if (!(ws>0)) return
                    Hyprland.dispatch('hl.dsp.window.move({ '+target+', workspace = "'+ws+'" })')
                }
                Hyprland.dispatch("hl.dsp.focus({ "+target+" })")
                Hyprland.dispatch('hl.dsp.window.alter_zorder({ '+target+', mode = "top" })')
            }
            function operate(action) {
                if (root.locked) return
                if (!client) {
                    if (action==="zoom") maximized=!maximized
                    else if (action==="minimize") minimized=true
                    return
                }
                if (action==="minimize") {
                    Quickshell.execDetached(["omarchy-hyprland-window-minimize",Windows.address(client)])
                    return
                }
                for (const command of Windows.commands(client,action,screen)) Hyprland.dispatch(command)
            }
            function requestClose() { settingsPanel.requestClose() }
            function visitPending() {
                if (root.pendingSection < 0) return
                settingsPanel.visit(root.pendingSection)
                root.pendingSection = -1
            }
            Component.onCompleted: visitPending()
            title: "Cove System Settings"
            implicitWidth: 752
            implicitHeight: 720
            minimumSize: Qt.size(420,420)
            onVisibleChanged: if (!visible) root.opened = false
            CoveUi.SystemPanel {
                id: settingsPanel
                anchors.fill: parent
                prefs.trayItems: root.trayItems
                prefs.motion: prefs.studio.reduceMotion ? 0 : Style.duration(150)
                prefs.libraryPage: Component {
                    Wallpapers { panel: settingsPanel }
                }
                prefs.devicePage: Component {
                    Devices {
                        prefs: settingsPanel.prefs
                        section: settingsPanel.route
                        onNavigate: id=>settingsPanel.visit(id)
                        pendingChanges: settingsPanel.dirty
                        onProfile: (verb,data)=>adapter.execute(verb,data)
                    }
                }
                busy: adapter.running && ready
                onDismiss: if (!locked) root.opened = false
                onZoom: win.operate("zoom")
                onArrange: action=>win.operate(action)
                onMinimize: win.operate("minimize")
                onSave: changes => {
                    const observed={}
                    for (const key of Object.keys(changes)) observed[key]=initialValues[key]
                    adapter.execute("apply-reviewed",{changes,observed})
                }
            }
            Process {
                id: adapter
                property string action
                function execute(verb, data) {
                    if (running) return
                    action = verb
                    command = ["python3", "-B", decodeURIComponent(Qt.resolvedUrl("cove.py").toString().replace(/^(file|qs):\/\//, "")),
                               verb, JSON.stringify(data)]
                    running = true
                }
                Component.onCompleted: execute("status", {})
                stdout: StdioCollector {
                    onStreamFinished: {
                        try {
                            const result = JSON.parse(text)
                            if (result.error) settingsPanel.message = [result.error,result.hint].filter(Boolean).join(" ").slice(0,360)
                            else if (adapter.action==="export") settingsPanel.message=qsTr("Settings exported")
                            else if (adapter.action==="import") {
                                for (const key of settingsPanel.direct) if (key in result) settingsPanel.prefs[key]=result[key]
                                settingsPanel.message=qsTr("Review imported settings before applying.")
                            }
                            else if (adapter.action === "status") settingsPanel.load(result)
                            else Qt.callLater(()=>adapter.execute("status",{}))
                        } catch (e) { settingsPanel.message = qsTr("Could not read the system response.") }
                    }
                }
            }
        }
    }
}
