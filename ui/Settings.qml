pragma ComponentBehavior: Bound
import QtQuick
import "Hubs.js" as Hubs
import QtQuick.Controls.Basic

Rectangle {
    id: settings
    required property Preferences prefs
    required property int section
    property int actionInset: 0
    required property var sections
    required property bool canBack
    required property bool canForward
    signal navigate(int index)
    signal moveHistory(int direction)
    signal dismiss()
    signal minimize()
    signal zoom()
    signal arrange(string action)
    signal dragged(real dx, real dy)
    readonly property bool compact: width < 610 || height < 355
    readonly property int side: compact ? 0 : Math.min(226, width - 465)
    color: prefs.panel
    radius: settings.prefs.live ? 0 : 19

    Shortcut {
        sequence: "Ctrl+/"; enabled: settings.prefs.live
        onActivated: settings.navigate(9)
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
            onAccepted: {
                const index = settings.sections.findIndex(name => matches(name))
                if (index >= 0) {
                    settings.navigate(index)
                    clear()
                }
            }
            function matches(name) {
                const term = text.toLowerCase().trim()
                const i = settings.sections.indexOf(name)
                return name.toLowerCase().includes(term) || (settings.prefs.live &&
                    (Hubs.matches(i,term) || settings.prefs.controls.some(r => r.page === i && r.title.toLowerCase().includes(term)) ||
                    (["accent colors dark light glass","autohide position","clock seconds tray date 24-hour battery percentage status icons search wi-fi bluetooth sound display","background arc dark light follow appearance",
                     "scroll speed","tap drag scroll","tiling floating layout gaps corners borders shadows",
                     "about system themes","opacity motion dimming","shortcuts keybindings repeat","network ethernet dns wireless",
                     "devices","brightness night light","volume microphone","focus do not disturb","power battery lock idle sleep screen saver stay awake"][i] || "").includes(term)))

            }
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
                model: settings.prefs.live && settings.sections.length>18 ? [18,21,10,11,29,15,7,8,0,16,1,12,2,6,3,14,13,9,4,5,17,19,20,22,23,24,25,26,27,28,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45] : settings.sections.map((_,i)=>i)
                CoveButton {
                    id: entry
                    required property int modelData
                    readonly property int index: modelData
                    readonly property string title: settings.sections[index]
                    readonly property bool selected: settings.section === index
                    objectName: "page" + index
                    visible: search.matches(title)
                    width: parent.width
                    height: 32
                    radius: 8
                    fill: selected ? settings.prefs.accent : "transparent"
                    Accessible.name: title
                    Accessible.checked: selected
                    onClicked: settings.navigate(index)
                    Tile { visible: entry.index < 7; x: 8; y: 6; width: 20; height: 20; prefs: settings.prefs; kind: entry.index >= 6 ? 8 : entry.index }
                    Rectangle {
                        id: deviceTile
                        visible: entry.index >= 7
                        x: 8; y: 6; width: 20; height: 20; radius: 5
                        color: Hubs.meta(entry.index)?.[3] || ["#848592","#1988ff","#747881","#1682fc","#2286fb","#15a2e3","#f24b61","#ed3e48","#37bb56","#615be5","#387fca"][entry.index-7] || "transparent"
                        readonly property string mark: ["settings","","","wifi","bluetooth","display","sound","","battery"][entry.index-7] || ""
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
                            text: Hubs.meta(entry.index)?.[2] || ({16:"\uf1de",17:"\uf201",8:"\uf29a",9:"\uf11c",14:"\uf0f3"})[entry.index] || ""
                        }
                    }
                    Ink {
                        x: 35
                        height: parent.height
                        width: parent.width - 39
                        text: entry.title
                        color: entry.selected ? settings.prefs.accentText : settings.prefs.ink
                        font.weight: entry.selected ? Font.DemiBold : Font.Medium
                    }
                }
            }
            Ink {
                x: 8
                text: qsTr("No results")
                color: settings.prefs.muted
                visible: !settings.sections.some(name => search.matches(name))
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
                        onClicked: settings.moveHistory(index ? 1 : -1)
                        contentItem: Ink {
                            text: historyButton.index ? "›" : "‹"
                            font.pixelSize: 25
                            horizontalAlignment: Text.AlignHCenter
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
            text: settings.sections[settings.section]
        }
        CoveButton {
            visible: !settings.compact && settings.prefs.live && settings.section!==21
            anchors.right: parent.right; anchors.rightMargin: 15; y: 9
            property var saved: settings.prefs.studio.favorites || []
            readonly property bool marked: saved.includes(settings.section)
            text: marked ? "★" : "☆"; height: 32; width: 36; radius: 16
            fill: settings.prefs.group; ink: marked ? "#e59a18" : settings.prefs.muted
            Accessible.name: marked ? qsTr("Remove from Favorites") : qsTr("Add to Favorites")
            onClicked: settings.prefs.customize("favorites",marked ? saved.filter(i=>i!==settings.section) : saved.concat(settings.section))
        }
        ComboBox {
            visible: settings.compact
            objectName: "compactPage"
            x: 174
            y: 10
            width: parent.width - x - 15
            height: 30
            model: settings.sections
            currentIndex: settings.section
            onActivated: index => settings.navigate(index)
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
        y: settings.section === 0 ? 62 : 51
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
            NumberAnimation {
                id: pageIn; target: pane; property: "opacity"; from: .62; to: 1
                duration: settings.prefs?.motion ?? 135; easing.type: Easing.OutCubic
            }
            width: parent.width - 12
            spacing: 16
            Loader {
            width: parent.width
            visible: !!item
            active: settings.section <= 6
            sourceComponent: switch (settings.section) {
                case 0: return appearance
                case 4: return mouse
                case 5: return pad
                case 6: return windows
                default: return settings.section <= 5 ? desktop : null
            }
            }
            Loader {
                width: parent.width
                active: (settings.section >= 10 || [7,9].includes(settings.section)) && settings.prefs.devicePage !== null
                visible: active && !!item
                sourceComponent: settings.prefs.devicePage
            }
            Loader {
                width: parent.width
                visible: active && !!item
                active: settings.prefs.live && [0,4,5,6,8,9].includes(settings.section)
                sourceComponent: Advanced { prefs: settings.prefs; section: settings.section }
            }
        }
    }
    function revealPage() {
        if (!prefs.live || !pageChoices) return
        let current=null
        for (let i=0;i<pageChoices.count;i++) {
            const item=pageChoices.itemAt(i)
            if (item?.objectName==="page"+section) { current=item; break }
        }
        if (!current || !current.visible) return
        const bottom=current.y+current.height
        if (bottom>pages.contentY+pages.height) pages.contentY=Math.max(0,bottom-pages.height)
        else if (current.y<pages.contentY) pages.contentY=current.y
    }
    onSectionChanged: {
        Qt.callLater(revealPage)
        if (visible && prefs && !prefs.studio.reduceMotion && prefs.live) pageIn.restart()
        scroller.cancelFlick(); scroller.contentY = 0; Qt.callLater(() => scroller.contentY = 0) }
    Component { id: windows; Windows { prefs: settings.prefs } }
    Component { id: appearance; Appearance { prefs: settings.prefs } }
    Component { id: mouse; Pointer { prefs: settings.prefs; pad: false } }
    Component { id: pad; Pointer { prefs: settings.prefs; pad: true } }
    Component { id: desktop; DesktopOptions { prefs: settings.prefs; section: settings.section } }
    Shortcut {
        sequences: [StandardKey.Find]
        enabled: !settings.prefs.spaces.overview && settings.enabled && settings.visible && !settings.compact
        onActivated: { search.forceActiveFocus(); search.selectAll() }
    }
}
