pragma ComponentBehavior: Bound
import QtQuick
import "Hubs.js" as Hubs
import QtQuick.Controls.Basic

Rectangle {
    id: settings
    required property Preferences prefs
    required property int section
    property int route: section
    readonly property real scrollPosition: scroller.contentY
    property int actionInset: 0
    property bool initialized: true
    required property var sections
    required property bool canBack
    required property bool canForward
    signal navigate(int index)
    signal moveHistory(int direction, bool keyboard)
    signal dismiss()
    signal minimize()
    signal zoom()
    signal arrange(string action)
    signal dragged(real dx, real dy)
    readonly property bool compact: width < (prefs.live ? 665 : 610) || height < 355
    readonly property int side: compact ? 0 : Math.min(226, width - 465)
    readonly property var deviceView: devices.item
    readonly property bool writing: !!deviceView?.writing
    readonly property var order: prefs.live ? Hubs.owners : sections.map((_,i)=>i)
    readonly property var hits: prefs.live ? Hubs.results(search.text,sections,prefs.controls) :
        order.filter(i=>sections[i].toLowerCase().includes(search.text.toLowerCase().trim()))
    function clearQuery() {
        if (!search.text) return false
        search.clear()
        return true
    }
    function choose(route) {
        search.clear()
        navigate(route)
        Qt.callLater(revealPage)
    }
    color: prefs.panel
    radius: settings.prefs.live ? 0 : 19

    Shortcut {
        sequence: "Ctrl+/"; enabled: settings.prefs.live
        onActivated: settings.choose(9)
    }
    // Keep clicks on blank areas inside the window away from the desktop.
    MouseArea { anchors.fill: parent }
    Connections {
        target: settings.Window.window
        function onActiveFocusItemChanged() {
            const item = settings.Window.window.activeFocusItem
            if (!item || !item.visible) return
            let ancestor = item.parent
            while (ancestor && ancestor !== pane) ancestor = ancestor.parent
            if (!ancestor) return
            const top = item.mapToItem(pane, 0, 0).y
            const bottom = top + item.height
            if (top < scroller.contentY)
                scroller.contentY = Math.max(0, top - 8)
            else if (bottom > scroller.contentY + scroller.height)
                scroller.contentY = Math.min(scroller.contentHeight, bottom + 8) - scroller.height
        }
    }

    Rectangle {
        width: settings.side
        height: parent.height
        visible: !settings.compact
        color: settings.prefs.sidebar
        topLeftRadius: settings.prefs.live ? 0 : 19
        bottomLeftRadius: settings.prefs.live ? 0 : 19
        TextField {
            id: search
            objectName: "search"
            x: 10
            y: 60
            width: parent.width - 20
            height: 28
            leftPadding: 27
            rightPadding: 8
            maximumLength: 60
            font.family: "Adwaita Sans"
            font.pixelSize: 13
            color: settings.prefs.ink
            selectionColor: settings.prefs.colors[settings.prefs.highlight]
            placeholderText: qsTr("Search")
            placeholderTextColor: settings.prefs.muted
            onTextChanged: { pages.contentY=0; if (!text) Qt.callLater(settings.revealPage) }
            onAccepted: if (settings.hits.length) settings.choose(settings.hits[0])
            Keys.onEscapePressed: event=>{
                event.accepted=!!text
                if (text) clear()
            }
            Keys.onDownPressed: if (pageChoices.count) pageChoices.itemAt(0).forceActiveFocus()
            background: Rectangle {
                radius: 15
                color: settings.prefs.dark ? "#404044" : "#f1f1f2"
                border.width: search.activeFocus ? 2 : 1
                border.color: search.activeFocus ? settings.prefs.accent : settings.prefs.line
                Rectangle {
                    x: 10
                    y: 8
                    width: 10
                    height: 10
                    radius: 5
                    color: "transparent"
                    border.width: 1.5
                    border.color: settings.prefs.muted
                    Rectangle { x: 7; y: 9; width: 6; height: 2; rotation: 45; color: settings.prefs.muted }
                }
            }
        }
        Flickable {
            id: pages
            x: 10; y: 103
            width: parent.width - 20
            height: Math.max(0,parent.height-y-8)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentHeight: sidebar.implicitHeight
            contentWidth: width
            ScrollBar.vertical: ScrollBar { width: 4 }
            Column {
                id: sidebar
                width: parent.width
            Repeater {
                id: pageChoices
                model: settings.prefs.live ? settings.hits : settings.order
                CoveButton {
                    id: entry
                    required property int modelData
                    required property int index
                    readonly property int route: modelData
                    readonly property bool child: settings.prefs.live && !settings.order.includes(route)
                    readonly property int gap: settings.prefs.live && !search.text.trim() && index>0 && Hubs.groups.some(g=>g[0]===route) ? 12 : 0
                    readonly property string title: settings.sections[route]
                    readonly property bool selected: child ? settings.route===route : settings.section===route
                    objectName: "page" + route
                    visible: settings.prefs.live || settings.hits.includes(route)
                    width: parent.width
                    height: (child ? 43 : 31)+gap
                    topInset: gap
                    radius: 8
                    fill: selected ? settings.prefs.accent : "transparent"
                    Accessible.name: title
                    Accessible.checked: selected
                    onClicked: settings.choose(route)
                    Keys.onDownPressed: if (index+1<pageChoices.count) pageChoices.itemAt(index+1).forceActiveFocus()
                    Keys.onUpPressed: if (index) pageChoices.itemAt(index-1).forceActiveFocus(); else search.forceActiveFocus()
                    onActiveFocusChanged: if (activeFocus) settings.revealRow(this)
                    Tile { visible: entry.route < 7; x: 8; y: entry.gap+(entry.child ? 11 : 5); width: 20; height: 20; prefs: settings.prefs; kind: entry.route >= 6 ? 8 : entry.route }
                    Rectangle {
                        id: deviceTile
                        visible: entry.route >= 7
                        x: 8; y: entry.gap+(entry.child ? 11 : 5); width: 20; height: 20; radius: 5
                        color: Hubs.meta(entry.route)?.[3] || ["#848592","#1988ff","#747881","#1682fc","#2286fb","#15a2e3","#f24b61","#ed3e48","#37bb56","#615be5","#387fca"][entry.route-7] || "transparent"
                        readonly property string mark: ["settings","","","wifi","bluetooth","display","sound","","battery"][entry.route-7] || ""
                        Loader {
                            active: !!parent.mark
                            anchors.centerIn: parent
                            sourceComponent: StatusGlyph {
                                width: 19; height: 14; ink: "white"
                                symbol: deviceTile.mark
                            }
                        }
                        Ink {
                            visible: !parent.mark
                            anchors.centerIn: parent; color: "white"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12
                            text: Hubs.meta(entry.route)?.[2] || ({16:"\uf1de",17:"\uf201",8:"\uf29a",9:"\uf11c",14:"\uf0f3"})[entry.route] || ""
                        }
                    }
                    Ink {
                        x: 35
                        y: entry.gap+(entry.child ? 4 : 0)
                        height: entry.child ? 18 : 31
                        width: parent.width - 39
                        text: entry.title
                        color: entry.selected ? settings.prefs.accentText : settings.prefs.ink
                        font.weight: entry.selected ? Font.DemiBold : Font.Medium
                    }
                    Ink {
                        visible: entry.child
                        x: 35; y: 22; height: 16; width: parent.width-39
                        font.pixelSize: 11
                        text: entry.child ? settings.sections[Hubs.owner(entry.route)] : ""
                        color: entry.selected ? settings.prefs.accentText : settings.prefs.muted
                    }
                }
            }
            Ink {
                x: 8
                text: qsTr("No results")
                color: settings.prefs.muted
                visible: !settings.hits.length
            }
        }
        }
    }

    Item {
        width: parent.width
        height: 50
        MouseArea {
            anchors.fill: parent
            property point origin
            property bool moving: false
            onPressed: mouse => {
                origin = Qt.point(mouse.x, mouse.y)
                moving=false
            }
            onPositionChanged: mouse => {
                if (!pressed || moving) return
                const dx=mouse.x-origin.x, dy=mouse.y-origin.y
                if (settings.prefs.live && settings.Window.window) {
                    if (Math.hypot(dx,dy)>6) moving=settings.Window.window.startSystemMove()
                } else settings.dragged(dx,dy)
            }
            onDoubleClicked: settings.zoom()
        }
        Row {
            x: 14
            y: 14
            spacing: 0
            HoverHandler { id: lightsHover }
            Repeater {
                model: [qsTr("Close"), qsTr("Minimize"), qsTr("Zoom")]
                CoveButton {
                    id: light
                    required property int index
                    required property string modelData
                    objectName: "light" + index
                    width: 22
                    height: 22
                    background: Item {}
                    padding: 0
                    Accessible.name: modelData
                    onHoveredChanged: if (index===2 && settings.prefs.live) {
                        if (hovered) { leave.stop(); enter.restart() }
                        else { enter.stop(); leave.restart() }
                    }
                    onClicked: {
                        enter.stop(); positions.visible=false
                        if (index === 0) settings.dismiss()
                        else if (index === 1) settings.minimize()
                        else settings.zoom()
                    }
                    contentItem: Item {
                        Rectangle {
                            width: 14
                            height: 14
                            anchors.centerIn: parent
                            radius: 7
                            color: settings.prefs.live && !settings.Window.active && !lightsHover.hovered ? "#9d9da2" : ["#ff6059", "#ffbd2e", "#29c841"][light.index]
                            border.color: "#19000000"
                            Canvas {
                                anchors.fill: parent
                                visible: lightsHover.hovered || light.visualFocus
                                onVisibleChanged: if (visible) requestPaint()
                                onPaint: {
                                    const ctx=getContext("2d")
                                    ctx.clearRect(0,0,width,height)
                                    ctx.strokeStyle="#69000000"
                                    ctx.fillStyle="#69000000"
                                    ctx.lineWidth=1.35
                                    ctx.lineCap="round"
                                    ctx.beginPath()
                                    if (light.index===0) {
                                        ctx.moveTo(4.5,4.5); ctx.lineTo(9.5,9.5)
                                        ctx.moveTo(4.5,9.5); ctx.lineTo(9.5,4.5)
                                    } else if (light.index===1) {
                                        ctx.moveTo(3.75,7); ctx.lineTo(10.25,7)
                                    } else {
                                        ctx.moveTo(4,4); ctx.lineTo(9,4); ctx.lineTo(4,9)
                                        ctx.moveTo(10,10); ctx.lineTo(5,10); ctx.lineTo(10,5)
                                        ctx.fill()
                                        return
                                    }
                                    ctx.stroke()
                                }
                            }
                        }
                    }
                }
            }
        }
        Rectangle {
            id: history
            x: settings.compact ? 90 : settings.side + 8
            y: 8
            width: 72
            height: 35
            radius: 18
            color: settings.prefs.group
            border.color: settings.prefs.line
            Rectangle { anchors.centerIn: parent; width: 1; height: 20; color: settings.prefs.track }
            Row {
                Repeater {
                    model: [qsTr("Back"), qsTr("Forward")]
                    CoveButton {
                        required property int index
                        required property string modelData
                        id: historyButton
                        objectName: "history" + index
                        width: 36
                        height: 35
                        radius: 18
                        Accessible.name: modelData
                        enabled: index ? settings.canForward : settings.canBack
                        onClicked: settings.moveHistory(index ? 1 : -1,visualFocus)
                        contentItem: Item {
                            Chevron {
                                anchors.rightMargin: (parent.width-width)/2
                                ink: settings.prefs.ink; span: 12; weight: 1.7
                                rotation: historyButton.index ? -90 : 90
                            }
                        }
                    }
                }
            }
        }
        Ink {
            visible: !settings.compact
            x: history.x + history.width + 12
            height: 50
            font.pixelSize: 15
            font.weight: Font.DemiBold
            objectName: "pageTitle"
            width: parent.width-x-16
            text: settings.sections[settings.route]
        }
        Picker {
            prefs: settings.prefs
            visible: settings.compact
            id: compactPicker
            objectName: "compactPage"
            leftPadding: 13; rightPadding: 32
            background: Rectangle {
                radius: 11; color: settings.prefs.group
                border.color: compactPicker.visualFocus ? settings.prefs.accent : settings.prefs.line
            }
            contentItem: Ink { text: compactPicker.displayText; font.weight: Font.DemiBold; color: settings.prefs.ink }
            displayText: settings.sections[settings.route]
            indicator: Chevron { ink: settings.prefs.muted; anchors.rightMargin: 9 }
            x: 174
            y: 10
            width: parent.width - x - 15
            height: 30
            model: settings.order.map(i=>settings.sections[i])
            currentIndex: settings.order.indexOf(settings.section)
            onActivated: index => settings.choose(settings.order[index])
            Accessible.name: qsTr("Settings page")
        }
    }

    Timer { id: enter; interval: 420; onTriggered: positions.visible=true }
    Timer { id: leave; interval: 300; onTriggered: positions.visible=false }
    Rectangle {
        id: positions
        z: 8; x: 14; y: 40; visible: false
        width: 218; height: 112; radius: 15
        color: settings.prefs.group; border.color: settings.prefs.line
        HoverHandler { onHoveredChanged: if (hovered) leave.stop(); else leave.restart() }
        Grid {
            anchors.centerIn: parent; columns: 2; spacing: 4
            Repeater {
                model: [qsTr("Left Half"),qsTr("Right Half"),qsTr("Top Left"),qsTr("Top Right"),qsTr("Bottom Left"),qsTr("Bottom Right")]
                CoveButton {
                    required property int index
                    required property string modelData
                    width: 98; height: 29
                    text: modelData; fill: settings.prefs.panel
                    onClicked: {
                        positions.visible=false
                        settings.arrange(["left","right","tl","tr","bl","br"][index])
                    }
                }
            }
        }
    }

    Flickable {
        id: scroller
        objectName: "viewport"
        x: settings.side + 20 + Math.max(0,Math.floor((parent.width-settings.side-620)/2))
        y: settings.route === 0 ? 62 : 51
        width: Math.min(592,parent.width - x - 8)
        height: parent.height - y - 14 - settings.actionInset
        clip: true
        contentWidth: width
        contentHeight: pane.height + 8
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {
            policy: settings.prefs.scrollBars === 2 ? ScrollBar.AlwaysOn : ScrollBar.AsNeeded
            active: scroller.moving || (settings.prefs.scrollBars === 0 && hover.hovered)
        }
        HoverHandler { id: hover }
        Column {
            id: pane
            transform: Translate { id: shift }
            width: parent.width - 12
            spacing: 16
            // Keep the three expensive local control trees after first use.
            // Device readers and the wallpaper library still unload on exit.
            component LocalPage: Loader {
                required property int destination
                property bool retained: false
                width: pane.width
                readonly property bool current: settings.initialized && settings.route===destination
                visible: current
                active: current || retained
                onCurrentChanged: if (current && settings.prefs.live) retained=true
            }
            LocalPage { destination: 0; sourceComponent: appearance }
            LocalPage { destination: 1; sourceComponent: DesktopOptions { prefs: settings.prefs; section: 1 } }
            LocalPage { destination: 2; sourceComponent: DesktopOptions { prefs: settings.prefs; section: 2 } }
            Loader {
                width: parent.width
                visible: !!item
                sourceComponent: switch (settings.route) {
                    case 3: return desktop
                    case 4: return mouse
                    case 5: return pad
                    case 6: return windows
                    default: return null
                }
            }
            Loader {
                width: parent.width
                visible: active && !!item
                active: settings.prefs.live && [0,4,5,6,8,9].includes(settings.route)
                sourceComponent: Advanced { prefs: settings.prefs; section: settings.route }
            }
            Loader {
                width: parent.width; visible: active
                active: settings.prefs.live && [8,39].includes(settings.route)
                sourceComponent: Rectangle {
                    radius: 12; color: settings.prefs.group; implicitHeight: flag.height
                    Setting {
                        id: flag
                        prefs: settings.prefs; last: true; studioFlag: true
                        key: settings.route===8 ? "reduceMotion" : "presentation"
                        title: settings.route===8 ? qsTr("Reduce motion") : qsTr("Presentation mode")
                        detail: settings.route===8 ? qsTr("Limit animations in Cove") : qsTr("Hide Cove previews, notifications and personal widgets")
                    }
                }
            }
            Loader {
                id: devices
                width: parent.width
                active: settings.prefs.devicePage !== null
                visible: active && !!item
                sourceComponent: settings.prefs.devicePage
            }
        }
    }
    // The parent page may have to recreate its controls before it can scroll.
    property real restoreY: 0
    property int focusRoute: -1
    function arrive(offset,direction,previous=-1) {
        // A retained page can still own keyboard focus while hidden.
        let focused=Window.window?.activeFocusItem
        while (focused && focused!==pane) focused=focused.parent
        if (focused===pane) scroller.forceActiveFocus(Qt.OtherFocusReason)
        scroller.cancelFlick()
        scroller.contentY=0
        restoreY=Math.max(0,offset)
        focusRoute=previous
        if (restoreY>0 || focusRoute>=0) Qt.callLater(restorePosition)
        slide.stop()
        shift.x=0
        if (direction && prefs.motion>0) {
            slide.from=direction*14
            slide.start()
        }
    }
    function restorePosition() {
        pane.forceLayout()
        const button=focusRoute>=0 ? deviceView?.linkFor?.(focusRoute) : null
        if (button && button.visible) button.forceActiveFocus(Qt.BacktabFocusReason)
        focusRoute=-1
        scroller.contentY=Math.min(restoreY,Math.max(0,scroller.contentHeight-scroller.height))
    }
    NumberAnimation {
        id: slide
        target: shift; property: "x"; to: 0
        duration: Math.min(settings.prefs.motion,150); easing.type: Easing.OutCubic
    }
    function revealRow(current) {
        if (!current || !current.visible) return
        const bottom=current.y+current.height
        if (bottom>pages.contentY+pages.height) pages.contentY=Math.max(0,bottom-pages.height)
        else if (current.y<pages.contentY) pages.contentY=current.y
    }
    function revealPage() {
        if (!prefs.live || !pageChoices) return
        let current=null
        for (let i=0;i<pageChoices.count;i++) {
            const item=pageChoices.itemAt(i)
            if (item?.objectName==="page"+section) { current=item; break }
        }
        revealRow(current)
    }
    onSectionChanged: {
        Qt.callLater(revealPage)
        scroller.cancelFlick()
        scroller.contentY=0
    }
    Component { id: windows; Windows { prefs: settings.prefs } }
    Component { id: appearance; Appearance { prefs: settings.prefs } }
    Component { id: mouse; Pointer { prefs: settings.prefs; pad: false } }
    Component { id: pad; Pointer { prefs: settings.prefs; pad: true } }
    Component { id: desktop; DesktopOptions { prefs: settings.prefs; section: 3 } }
    Shortcut {
        sequences: [StandardKey.Find]
        enabled: !settings.prefs.spaces.overview && settings.enabled && settings.visible && !settings.compact
        onActivated: { search.forceActiveFocus(); search.selectAll() }
    }
}
