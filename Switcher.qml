pragma ComponentBehavior: Bound
import QtQuick
import Qt.labs.folderlistmodel
import qs.Commons
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Hyprland
import "ui/Backend.js" as Backend
import "ui" as CoveUi
import "ui/WindowModel.js" as Windows
import "ui/AppIcon.js" as Icons
import "ui/SwitchModel.js" as SwitchModel
import "ui/NoticeModel.js" as Notices

Item {
    id: root
    Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
    function translated(text) { return strings.t(text,text) }
    property var shell: null
    property var manifest: null
    readonly property string home: Quickshell.env("HOME")
    WatchedFile { id: configFile; path: root.home+"/.config/omarchy/shell.json" }
    WatchedFile { id: prefsFile; path: root.home+"/.local/state/omarchy/cove/settings.json" }
    WatchedFile { id: mapFile; path: root.home+"/.local/state/omarchy/cove/icons.json" }
    function parse(data) {
        try { return JSON.parse(data) || {} } catch (e) { return {} }
    }
    readonly property var iconMap: parse(mapFile.text)
    readonly property var prefs: parse(prefsFile.text)
    readonly property var shellConfig: parse(configFile.text)
    readonly property bool ownDock: !!shellConfig.disabledPlugins?.includes("omarchy.dock") && !!shellConfig.bar?.layout?.left?.some(item=>item.id==="vahid.cove")
    readonly property var studio: prefs.studio || ({})
    readonly property string desktopImage: {
        const path=prefs.wallpaper
        if (typeof path==="string") return /\.(png|jpe?g|bmp|webp|svg)$/i.test(path) ? "file://"+path.split("/").map(encodeURIComponent).join("/") : ""
        const name=["gold","lake","coast","arc-light","arc-dark",prefs.appearance ? "arc-dark" : "arc-light"][path]
        return name ? Qt.resolvedUrl("assets/"+name+".png").toString() : ""
    }
    BlurState { id: blur; enabled: root.ownDock }
    readonly property bool blurAvailable: blur.available
    CaptureState { id: capture; enabled: root.ownDock; manual: !!root.studio.presentation; locked: root.locked }
    readonly property bool privateSession: capture.protectedView
    readonly property bool previewsAllowed: !privateSession && prefs.windowPreviews!==false
    onPrivateSessionChanged: if (privateSession) { overview=false; cancel() }
    property var pendingStudio: ({})
    function customize(key,value) {
        const next=Object.assign({},pendingStudio)
        next[key]=value
        pendingStudio=next
        flushStudio.restart()
    }
    function entry(key,name,value) {
        const values=Object.assign({},pendingStudio[key] || studio[key] || {})
        if (!value) delete values[name]
        else values[name]=value
        customize(key,values)
    }
    Timer {
        id: flushStudio; interval: 180
        onTriggered: {
            if (root.locked || !root.ownDock) return
            if (saving.running) { restart(); return }
            saving.command=["python3","-B",decodeURIComponent(Qt.resolvedUrl("cove.py").toString().replace(/^(file|qs):\/\//,"")),
                            "customize",JSON.stringify(root.pendingStudio)]
            root.pendingStudio=({})
            saving.running=true
        }
    }
    function appKey(t) {
        const id=t.wayland?.appId || t.lastIpcObject?.class || ""
        return id && (DesktopEntries.heuristicLookup(id)?.id || id)
    }
    property var opened: []
    function applyRule(t) {
        const id=appKey(t)
        const raw=t.lastIpcObject?.class || id
        const destination=studio.assign?.[id] || studio.assign?.[raw]
        if (destination && destination!==t.workspace.id) moveWindow(t,destination)
        const action=studio.rules?.[id] || studio.rules?.[raw]
        if (!action || action==="off" || (t.lastIpcObject?.fullscreen && ["zoom","full"].includes(action))) return
        const screen=Quickshell.screens.find(s=>s.name===t.monitor?.name)
        for (const command of Windows.commands(t,action,screen)) Hyprland.dispatch(command)
    }
    Timer {
        id: settle; interval: 135
        onTriggered: {
            const waiting=[]
            if (root.ownDock && !root.locked) for (const row of root.opened) {
                const t=Hyprland.toplevels.values.find(t=>Windows.address(t)===row.address)
                if (t && Windows.visible(t,0,true) && t.workspace.id>0) root.applyRule(t)
                else if (row.at>Date.now()-900) waiting.push(row)
            }
            root.opened=waiting
            if (waiting.length) restart()
        }
    }
    function cornerAction(action,id) {
        if (locked || !ownDock) return
        if (action==="overview") showOverview("")
        else if (action==="apps") toggleApps()
        else if (action==="desktop") showDesktop(id)
        else if (action==="settings" || action==="control") Quickshell.execDetached(["omarchy-shell","coveSettings","show",action])
    }
    Variants {
        model: root.ownDock && !root.locked && (root.studio.walls || root.studio.pair) ? Quickshell.screens : []
        PanelWindow {
            id: backdrop
            required property var modelData
            screen: modelData
            readonly property int desktop: Hyprland.monitorFor(screen)?.activeWorkspace?.id || 1
            readonly property string file: root.studio.walls?.[desktop] || root.studio.pair?.[root.prefs.appearance ? "night" : "day"] || ""
            anchors { left: true; top: true; right: true; bottom: true }
            mask: Region {}
            visible: !!file
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "cove-wallpaper"
            WlrLayershell.layer: WlrLayer.Bottom
            Image {
                anchors.fill: parent; fillMode: Image.PreserveAspectCrop
                sourceSize.width: Math.min(5120,backdrop.screen.width*backdrop.screen.devicePixelRatio)
                source: backdrop.file ? "file://"+backdrop.file.split("/").map(encodeURIComponent).join("/") : ""
                asynchronous: true; cache: false
            }
        }
    }
    property var defaults: ({})
    Process {
        running: root.ownDock
        command: Backend.read(decodeURIComponent(Qt.resolvedUrl("settings_data.py").toString().replace(/^(file|qs):\/\//, "")), "launchers")
        stdout: StdioCollector { onStreamFinished: root.defaults = root.parse(text) }
    }
    readonly property var iconCache: {
        const generation = [iconMap, defaults, DesktopEntries.applications.values, prefs.studio?.icons]
        return new Map()
    }
    function coveIcon(icon,id) {
        const key=JSON.stringify([icon,id])
        if (!iconCache.has(key)) {
            const custom=prefs.studio?.icons?.[id] || prefs.studio?.icons?.[defaults[id]]
            iconCache.set(key,custom ? "file://"+custom.split("/").map(encodeURIComponent).join("/") : resolveIcon(icon,id))
        }
        return iconCache.get(key)
    }
    function resolveIcon(icon,id) {
        const role = defaults[id || icon]
        const app = role ? DesktopEntries.byId(role) : null
        const actual = app?.icon || icon || ""
        // Legacy local packs used a basename for absolute icon paths.
        const name = Icons.lookup(iconMap,actual,app?.id || id)
        if (typeof name==="string" && /^[a-zA-Z0-9._+-]+$/.test(name))
            return "file://"+home+"/.config/omarchy/icons/cove-mac/"+name+".svg"
        return Icons.resolve(actual) || Quickshell.iconPath(actual, true)
    }
    property var queuedChanges: ({})
    function adjust(changes) {
        if (locked || !ownDock) return
        if (saving.running) {
            queuedChanges=Object.assign({},queuedChanges,changes)
            return
        }
        saving.command=["python3","-B",decodeURIComponent(Qt.resolvedUrl("cove.py").toString().replace(/^(file|qs):\/\//, "")),"apply",JSON.stringify(changes)]
        saving.running=true
    }
    Process {
        id: saving
        onExited: code=>{
            if (code!==0) console.warn("Cove could not save desktop changes")
            const next=root.queuedChanges
            root.queuedChanges=({})
            if (Object.keys(next).length) Qt.callLater(()=>root.adjust(next))
        }
    }
    property alias arrangement: arrangement
    DockOrder { id: arrangement; home: root.home; pins: root.shellConfig.dock?.pinned || [] }
    function refreshDock() { if (!refresh.running && !locked) refresh.start() }
    Timer {
        id: refresh
        interval: 32
        onTriggered: if (root.ownDock && !root.locked) {
            Hyprland.refreshWorkspaces()
            Hyprland.refreshToplevels()
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (root.current>=0 && ["workspacev2","focusedmon","monitorremoved","configreloaded"].includes(event.name))
                root.cancel()
            if (event.name==="openwindow" && root.ownDock && !root.locked && (root.studio.assign || root.studio.rules)) {
                const address=Windows.address({address:String(event.data).split(",")[0]})
                if (address) {
                    root.opened=root.opened.slice(-63).concat([{address,at:Date.now()}])
                    root.refreshDock()
                    if (!settle.running) settle.start()
                }
            }
            if (root.ownDock && ["fullscreen","movewindowv2","changefloatingmode","togglegroup"].includes(event.name)) root.refreshDock()
        }
    }
    Variants {
        model: root.ownDock ? Quickshell.screens : []
        Dock { host: root; config: root.shellConfig.dock || ({}); options: root.prefs }
    }
    // Preserve Omarchy's Apps shortcut, menu action and layout refresh IPC.
    LazyLoader {
        active: root.ownDock
        ShellIpc {
            target: "omarchy.dock"
            function refresh(): void { root.refreshDock() }
            function apps(): void { root.toggleApps() }
        }
    }
    readonly property int newDesktop: Windows.nextSpace(Hyprland.focusedMonitor?.activeWorkspace?.id || 1,
        Hyprland.workspaces.values.map(w=>w.id).concat(addedSpaces))
    function moveWindow(client,id) {
        const target=Windows.selector(client)
        if (!ownDock || locked || !target || !Number.isInteger(id) || id<1) return
        Hyprland.dispatch('hl.dsp.window.move({ '+target+', workspace = "'+id+'", follow = false })')
    }
    function fullDesktop(client) {
        const id=newDesktop
        const target=Windows.selector(client)
        if (!ownDock || locked || !target || !id || !(client.workspace?.id>0)) return
        Hyprland.dispatch('hl.dsp.window.move({ '+target+', workspace = "'+id+'", follow = true })')
        Hyprland.dispatch('hl.dsp.window.fullscreen({ '+target+', mode = "fullscreen", action = "set" })')
    }
    property var desktopWindows: ({})
    function showDesktop(id) {
        if (locked || !ownDock || !(id>0)) return
        const clients=Hyprland.toplevels.values
        const restore=desktopWindows[id] || []
        if (restore.length) {
            for (const address of restore) {
                const client=clients.find(t=>t.address===address && t.workspace?.name==="special:minimized" && Windows.origin(t)===id)
                if (client) activate([client])
            }
            delete desktopWindows[id]
            return
        }
        const items=clients.filter(t=>t.workspace?.id===id && Windows.visible(t,id,false) && !t.lastIpcObject?.pinned)
        if (!items.length) return
        desktopWindows[id]=items.map(t=>t.address)
        for (const client of items) {
            const target=Windows.selector(client)
            Hyprland.dispatch('hl.dsp.window.tag({ '+target+', tag = "+omarchy-minimized-from-'+id+'" })')
            Hyprland.dispatch('hl.dsp.window.move({ '+target+', workspace = "special:minimized", follow = false })')
        }
        Hyprland.dispatch('hl.dsp.focus({ workspace = "'+id+'" })')
    }
    Variants {
        model: root.ownDock && root.prefs.wallpaperClick && !root.locked ? Quickshell.screens : []
        PanelWindow {
            id: background
            required property var modelData
            screen: modelData
            anchors { left: true; top: true; right: true; bottom: true }
            color: "transparent"
            WlrLayershell.namespace: "cove-desktop"
            WlrLayershell.layer: WlrLayer.Bottom
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: 0
            MouseArea {
                anchors.fill: parent
                onClicked: root.showDesktop(Hyprland.monitorFor(background.screen)?.activeWorkspace?.id)
            }
        }
    }
    LazyLoader {
        active: root.ownDock && !!root.studio.desktopFiles && !root.privateSession
        DesktopFiles { host: root }
    }
    readonly property var dashboard: dashboardLoader.item
    readonly property bool statusMonitor: ["right","tray"].some(section=>
        shellConfig.bar?.layout?.[section]?.some(row=>row.id==="vahid.cove" &&
            row.statusItems?.some(mark=>mark.id==="harshith.system-monitor")))
    readonly property bool widgetsVisible: !!prefs.desktopWidgets && !privateSession
    LazyLoader {
        id: dashboardLoader
        active: root.ownDock && !root.locked && (root.widgetsVisible || root.statusMonitor)
        Dashboard {
            studio: root.widgetsVisible ? root.studio : ({})
            weather: root.widgetsVisible && !!root.prefs.weatherWidget
            statusMonitor: root.statusMonitor
        }
    }
    Variants {
        model: root.ownDock && root.prefs.desktopWidgets && !root.privateSession ? Quickshell.screens : []
        Widgets { host: root }
    }
    Variants {
        model: root.ownDock && root.prefs.hotCorner && !root.locked && !root.overview && !root.gridOpen ? Quickshell.screens : []
        Item {
            id: corners
            required property var modelData
            Variants {
                model: ["tl","tr","bl","br"].filter(k=>(root.studio.corners?.[k] ?? (k==="tl" ? "overview" : "off"))!=="off")
                PanelWindow {
                    id: cornerWindow
                    required property string modelData
                    screen: corners.modelData
                    anchors {
                        left: cornerWindow.modelData.endsWith("l"); right: !left
                        top: cornerWindow.modelData.startsWith("t"); bottom: !top
                    }
                    implicitWidth: 4; implicitHeight: 4; color: "transparent"
                    WlrLayershell.namespace: "cove-corner"
                    WlrLayershell.layer: WlrLayer.Overlay
                    exclusionMode: ExclusionMode.Ignore
                    HoverHandler { id: corner }
                    Timer {
                        running: corner.hovered; interval: 360
                        onTriggered: root.cornerAction(root.studio.corners?.[cornerWindow.modelData] || "overview",
                            Hyprland.monitorFor(cornerWindow.screen)?.activeWorkspace?.id || 1)
                    }
                }
            }
        }
    }
    LazyLoader {
        id: liveNotices
        active: root.ownDock && !root.privateSession && (root.prefs.dockBadges!==false || root.prefs.noticeHistory===true)
        WatchedFile {
            path: root.home+"/.local/state/omarchy/notifications/live.json"
            onTextChanged: root.queueArchive()
            Component.onCompleted: root.queueArchive()
        }
    }
    // Let Omarchy archive its own notifications. The IPC matches substrings,
    // so re-check the live rows before each request and never use dismissAll.
    property var archiveAttempts: []
    readonly property bool collectCrashes: ownDock && !privateSession && !locked && prefs.noticeHistory===true && !studio.nativeCrashes
    onCollectCrashesChanged: if (collectCrashes) Qt.callLater(queueArchive)
    function queueArchive() {
        if (!archiveDelay.running && !archive.running) archiveDelay.start()
    }
    Timer {
        id: archiveDelay
        interval: 120
        onTriggered: {
            if (!root.collectCrashes) return
            const targets=Notices.archiveTargets(liveNotices.item?.text)
            const next=targets.find(t=>!root.archiveAttempts.includes(t.id))
            if (!next) return
            root.archiveAttempts=root.archiveAttempts.concat(targets.filter(t=>t.title===next.title).map(t=>t.id)).slice(-100)
            archive.command=["omarchy-shell","notifications","dismiss",next.title]
            archive.running=true
        }
    }
    Process {
        id: archive
        onExited: archiveDelay.restart()
    }
    readonly property var badges: {
        if (privateSession) return new Map()
        const list=parse(liveNotices.item?.text || "[]")
        const counts=new Map()
        if (Array.isArray(list)) for (const n of list.slice(0,100)) {
            const policy=studio.notices?.[n?.app] || studio.notices?.[n?.appIcon]
            if (policy==="silent" || policy==="hidden") continue
            const ids=new Set([n?.app,n?.appIcon].filter(v=>typeof v==="string" && v).map(v=>v.slice(0,128).toLowerCase()))
            for (const id of ids) counts.set(id,(counts.get(id)||0)+1)
        }
        return counts
    }
    // A foreign Fontconfig installation can recreate its rejected index.
    // Watch only this directory key, debounce rebuilds and never repair on startup.
    FolderListModel {
        id: indexes
        readonly property string base: Quickshell.env("XDG_CACHE_HOME") || root.home+"/.cache"
        folder: root.ownDock ? "file://"+base+"/fontconfig" : ""
        nameFilters: ["3830d5c3ddfd5cd38a049b759396e72e-*.cache-*"]
        showDirs: false
        onCountChanged: if (root.ownDock) checkDelay.restart()
        onDataChanged: if (root.ownDock) checkDelay.restart()
    }
    Timer {
        id: checkDelay
        interval: 1800
        onTriggered: {
            if (!root.ownDock) return
            if (cacheCheck.running) restart()
            else if (!indexes.count) cacheCheck.reported=false
            else cacheCheck.running=true
        }
    }
    FileView {
        id: lastWarning
        path: root.home+"/.local/state/omarchy/cove/font-warning-ms"
        blockAllReads: true; blockWrites: true; printErrors: false
    }
    Process {
        id: cacheCheck
        property bool reported: false
        command: ["python3","-B",decodeURIComponent(Qt.resolvedUrl("cove.py").toString().replace(/^(file|qs):\/\//,"")),"font-check"]
        stdout: StdioCollector {
            onStreamFinished: {
                const state=root.parse(text).status
                if (state==="clear") cacheCheck.reported=false
                if (state!=="conflict" || cacheCheck.reported || !root.ownDock) return
                cacheCheck.reported=true
                const age=Date.now()-Number(lastWarning.text())
                if (age>=0 && age<86400000) return
                lastWarning.setText(String(Date.now()))
                Quickshell.execDetached(["omarchy-notification-send","--app-name","Cove","-u","normal",
                    qsTr("Some apps may show missing text"),qsTr("Open Cove Settings → Diagnostics → Cove Checks to back up and repair the font index."),
                    "--exec","omarchy-shell","coveSettings","show","checks"])
            }
        }
    }
    // Keep timed Focus across popup and shell reloads. A manual exit
    // cancels the deadline so a later manual session cannot be ended by it.
    FileView {
        id: deadline
        path: root.home+"/.local/state/omarchy/cove/focus-until"
        blockAllReads: true; blockWrites: true; printErrors: false
    }
    WatchedFile {
        id: quiet
        path: root.home+"/.local/state/omarchy/notifications/quiet.json"
        onTextChanged: if (root.ownDock && root.parse(text).dnd===false && Number(deadline.text())>0) deadline.setText("")
    }
    Timer {
        id: focusTimer
        readonly property real until: Number(deadline.text())
        running: root.ownDock && until>0 && root.parse(quiet.text).dnd===true
        interval: Math.max(100,Math.min(7200000,until-Date.now()))
        onTriggered: {
            if (Date.now()<until) { restart(); return }
            if (root.parse(quiet.text).dnd) Quickshell.execDetached(["omarchy-shell","notifications","setDnd","off"])
            deadline.setText("")
        }
    }
    // One wake-up at each local daylight boundary. Switching to another
    // wallpaper in Omarchy detaches the Arc pair in the Python adapter.
    Timer {
        id: schedule
        function update() {
            stop()
            if (!root.ownDock || root.locked || !root.prefs.autoAppearance) return
            const time=new Date()
            const hour=time.getHours()
            const dark=hour<7 || hour>=19
            if (Number(dark)!==root.prefs.appearance) root.adjust({appearance:Number(dark)})
            const next=new Date(time)
            next.setHours(hour<7 ? 7 : hour<19 ? 19 : 31,0,0,0)
            interval=Math.max(500,next-time)
            start()
        }
        onTriggered: update()
        Component.onCompleted: Qt.callLater(update)
    }
    onPrefsChanged: Qt.callLater(schedule.update)
    onOwnDockChanged: Qt.callLater(schedule.update)
    Variants {
        model: root.ownDock && root.studio.stage && !root.locked && !root.overview && !root.gridOpen ? Quickshell.screens : []
        Stage { host: root }
    }
    property bool overview: false
    property string filterApp: ""
    property var addedSpaces: []
    function showOverview(app) {
        if (!ownDock || locked) return
        cancel()
        gridOpen=false
        filterApp=app || ""
        overview=true
    }
    ShellIpc {
        target: "coveDesktop"
        function action(name: string): void { root.cornerAction(name,Hyprland.focusedMonitor?.activeWorkspace?.id || 1) }
        function overview(): void { root.showOverview("") }
        function cancelSwitch(): void { root.cancel() }
        function focusFor(minutes: int): void {
            if (!root.ownDock || root.locked || ![15,30,60,120].includes(minutes)) return
            deadline.setText(String(Date.now()+minutes*60000))
            Quickshell.execDetached(["omarchy-shell","notifications","setDnd","on"])
        }
    }
    LazyLoader {
        active: root.overview && root.ownDock && !root.locked
        Overview { host: root }
    }
    property bool gridOpen: false
    function toggleApps() {
        if (locked) return
        cancel()
        overview=false
        gridOpen = !gridOpen
    }
    LazyLoader {
        active: root.gridOpen && !root.locked
        Apps { host: root; onDismiss: root.gridOpen=false }
    }
    property var apps: []
    property var history: []
    property int current: -1
    readonly property bool switching: current>=0 && current<apps.length && !locked
    readonly property bool locked: !!shell && shell.sessionLocked
    readonly property var focused: Hyprland.activeToplevel
    readonly property string activeAddress: focused ? focused.address : ""
    property var recentApps: []
    onActiveAddressChanged: {
        if (current>=0) cancel()
        if (!activeAddress || locked) return
        history=SwitchModel.remember(history,activeAddress)
        const id=focused?.wayland?.appId || focused?.lastIpcObject?.class
        if (privateSession || !id || !prefs.studio?.recentApps) return
        const app=DesktopEntries.heuristicLookup(id) || DesktopEntries.byId(id)
        if (app && !app.noDisplay) recentApps=[app.id,...recentApps.filter(k=>k!==app.id)].slice(0,12)
    }
    onLockedChanged: {
        if (locked) { overview=false; gridOpen=false; cancel(); opened=[] }
        else { refreshDock(); if (Object.keys(pendingStudio).length) flushStudio.restart() }
        Qt.callLater(schedule.update)
    }


    function snapshot() {
        const windows = []
        const entries = new Map()
        for (const client of Hyprland.toplevels.values) {
            const w = client.wayland
            if (!Windows.visible(client,0,true)) continue
            const appId=Windows.isSettings(client) ? "cove-settings" : w?.appId || client.lastIpcObject.class
            if (!entries.has(appId)) entries.set(appId, DesktopEntries.heuristicLookup(appId))
            const id = entries.get(appId)?.id || appId
            windows.push({ id: id, address: client.address, rank: client.lastIpcObject?.focusHistoryID })
        }
        // The first activeToplevel update can arrive after the initial client list.
        const active = activeAddress || Hyprland.toplevels.values.find(t => t.activated || t.wayland?.activated)?.address
        const groups = SwitchModel.group(windows, active, history)
        for (const app of groups) {
            const entry = DesktopEntries.byId(app.id) || entries.get(app.id)
            app.name = entry?.name || app.id.split(".").pop()
            const icon = entry?.icon || (app.id==="zen" ? "zen-browser" : app.id)
            app.icon = coveIcon(icon,app.id)
            if (app.id==="cove-settings") { app.name=qsTr("System Settings"); app.icon=coveIcon("preferences-system") }
        }
        return groups
    }
    function step(direction) {
        if (locked) return
        overview=false
        gridOpen = false
        if (current < 0) {
            apps = snapshot()
            if (!apps.length) return
            current = apps[0].rank === -1 ? 0 : (direction > 0 ? -1 : 0)
        }
        current = SwitchModel.advance(current, direction, apps.length)
        expiry.restart()
        if (!alt.pressed) unpaired.restart()
        else unpaired.stop()
    }
    function cancel() {
        current = -1
        expiry.stop()
        unpaired.stop()
        apps = []
    }
    function commit() {
        if (!switching) return
        const chosen = apps[current]
        cancel()
        if (!chosen || locked) return
        activate(chosen.windows)
    }
    function activate(targets,raiseGroup=false) {
        if (locked) return
        // Re-resolve on release. A window may have disappeared while Alt was down.
        const clients = Hyprland.toplevels.values
        for (const target of targets) {
            if (!target) continue
            const w = clients.find(t => t.address === target.address)
            if (!w || !w.workspace) continue
            const addr = w.address.replace(/^0x/,"")
            if (!/^[0-9a-f]+$/i.test(addr)) continue
            const selector = 'window = "address:0x' + addr + '"'
            if (w.workspace.name === "special:minimized") {
                const origin=Windows.origin(w)
                const ws = origin>0 ? origin : Hyprland.focusedMonitor?.activeWorkspace?.id
                if (!(ws > 0)) return
                Hyprland.dispatch('hl.dsp.window.move({ ' + selector + ', workspace = "' + ws + '" })')
            }
            if (raiseGroup || w.address !== activeAddress || w.workspace.name==="special:minimized") {
                Hyprland.dispatch("hl.dsp.focus({ " + selector + " })")
                Hyprland.dispatch('hl.dsp.window.alter_zorder({ ' + selector + ', mode = "top" })')
            }
            return
        }
    }
    // A normal global shortcut gets a release paired to its press even if
    // the separate release-only binding is suppressed. Either can win.
    GlobalShortcut {
        id: alt
        appid: "cove"; name: "alt"; description: "Hold app switcher"
        onPressed: unpaired.stop()
        onReleased: root.commit()
    }
    // A remapped modifier or shell reload can supply Alt+Tab without an
    // Alt press. Finish the choice promptly if neither release arrives.
    Timer { id: unpaired; interval: 180; onTriggered: if (!alt.pressed) root.commit() }
    Timer { id: expiry; interval: 2500; onTriggered: root.cancel() }
    GlobalShortcut { appid: "cove"; name: "next"; description: "Next app"; onPressed: root.step(1) }
    GlobalShortcut { appid: "cove"; name: "previous"; description: "Previous app"; onPressed: root.step(-1) }
    GlobalShortcut { appid: "cove"; name: "commit"; description: "Switch app"; onPressed: root.commit(); onReleased: root.commit() }
    GlobalShortcut { appid: "cove"; name: "cancel"; description: "Cancel app switch"; onPressed: root.cancel() }

    PanelWindow {
        id: peek
        screen: overlay.screen
        visible: root.switching && root.previewsAllowed && !!client?.wayland
        WlrLayershell.namespace: "cove-preview"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        implicitWidth: 292; implicitHeight: 176
        anchors.top: true
        margins.top: Math.max(12,(screen.height-overlay.implicitHeight)/2-implicitHeight-14)
        mask: Region {}
        readonly property var client: root.current<0 ? null : Hyprland.toplevels.values.find(t=>t.address===root.apps[root.current]?.windows[0]?.address)
        Rectangle {
            anchors.fill: parent; radius: 17; color: "#eb24242b"; border.color: "#54ffffff"
            ScreencopyView {
                id: picture; anchors.horizontalCenter: parent.horizontalCenter
                readonly property real ratio: sourceSize.width/Math.max(1,sourceSize.height) || 1.6
                width: Math.min(264,126*ratio); height: width/ratio; y: (144-height)/2
                captureSource: peek.visible ? peek.client?.wayland || null : null
                live: false; paintCursor: false
            }
            CoveUi.AppTile {
                anchors.centerIn: parent; width: 76; visible: !picture.hasContent
                name: root.apps[root.current]?.name || ""; icon: root.apps[root.current]?.icon || ""
                options: root.prefs
            }
            CoveUi.Ink {
                width: parent.width-20; x: 10; y: 145; height: 23
                horizontalAlignment: Text.AlignHCenter; color: "white"; text: peek.client?.title || ""
            }
        }
    }
    PanelWindow {
        id: overlay
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) || Quickshell.screens[0]
        visible: root.switching
        WlrLayershell.namespace: "cove-switcher"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        implicitWidth: strip.implicitWidth
        implicitHeight: strip.implicitHeight
        mask: Region {}
        CoveUi.SwitchView {
            id: strip
            motion: root.studio.reduceMotion ? 0 : Style.duration(125)
            options: root.prefs
            apps: root.apps
            current: root.current
            available: Math.max(100, (overlay.screen?.width || 1280)-64)
        }
    }
}
