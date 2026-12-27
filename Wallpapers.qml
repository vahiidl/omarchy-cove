pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Quickshell.Io
import "ui" as CoveUi

Column {
    id: library
    required property CoveUi.SystemPanel panel
    readonly property var prefs: panel.prefs
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("settings_data.py").toString().replace(/^(file|qs):\/\//,""))
    property var rows: []
    property string error: ""
    property int page: 0
    property int revision: 0
    readonly property var current: rows.find(row=>row.active)
    readonly property var selected: rows.find(row=>row.path===prefs.wallpaper)
    readonly property var filtered: rows.filter(row=>{
        if (Number.isInteger(row.preset)) return false
        if (kind.currentIndex===1 && row.video) return false
        if (kind.currentIndex===2 && !row.video) return false
        if (kind.currentIndex===3 && !row.uhd) return false
        return (row.name+" "+row.group).toLowerCase().includes(search.text.trim().toLowerCase())
    })
    readonly property var shown: filtered.slice(page*9,page*9+9)
    spacing: 14
    Process {
        id: list
        command: ["python3","-B",library.script,"wallpapers"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const clean = library.prefs.wallpaper===library.panel.initialValues.wallpaper
                    library.rows=JSON.parse(text)
                    if (clean && library.current) {
                        const row = library.current
                        const preset = row.preset ?? -1
                        const following = library.prefs.wallpaper === 5 && preset === 3 + library.panel.initialValues.appearance
                        const pick = following ? 5 : preset < 0 ? row.path : preset
                        library.panel.initialValues.wallpaper=pick
                        library.prefs.wallpaper=pick
                    }
                    library.page=Math.max(0,Math.floor(library.filtered.indexOf(library.selected)/9))
                    library.error=""
                } catch(e) { library.error=qsTr("Unable to load wallpapers") }
            }
        }
    }
    function fetch() {
        const paths=shown.filter(row=>row.video && !row.cached).map(row=>row.path)
        if (selected?.video && !selected.cached && !paths.includes(selected.path)) paths.push(selected.path)
        if (!paths.length) return
        if (posters.running) { later.restart(); return }
        posters.command=["python3","-B",script,"posters",JSON.stringify(paths)]
        posters.running=true
    }
    onShownChanged: later.restart()
    onSelectedChanged: later.restart()
    Timer { id: later; interval: 180; onTriggered: library.fetch() }
    Process { id: posters; onExited: library.revision++ }
    component Picture: Rectangle {
        required property var row
        radius: 11; color: library.prefs.track
        Image {
            anchors.fill: parent; asynchronous: true; cache: false
            sourceSize: Qt.size(420,265)
            fillMode: Image.PreserveAspectCrop
            clip: true
            source: !parent.row ? "" : parent.row.video ? (parent.row.cached ? parent.row.url : library.revision ? parent.row.url+"?v="+library.revision : "") : parent.row.url
        }
        Rectangle {
            visible: !!parent.row?.video; x: 7; y: 7; width: 24; height: 20; radius: 8; color: "#90000000"
            CoveUi.Ink { anchors.centerIn: parent; color: "white"; text: "▶"; font.pixelSize: 10 }
        }
    }
    CoveUi.Ink {
        width: library.width; wrapMode: Text.Wrap; color: library.prefs.muted
        visible: Object.keys(library.prefs.studio.walls || {}).length>0 || Object.keys(library.prefs.studio.pair || {}).length>0
        text: qsTr("This is the base wallpaper. Desktop and light or dark wallpaper overrides take priority.")
    }
    CoveUi.WallpaperChoices {
        width: library.width
        prefs: library.panel.prefs
        externalTitle: library.selected?.name || library.error || (list.running ? qsTr("Loading wallpapers…") : qsTr("Wallpaper unavailable"))
        externalGroup: library.selected?.group || ""
        externalPreview: !library.selected ? "" : library.selected.video ?
            (library.selected.cached ? library.selected.url : library.revision ? library.selected.url+"?v="+library.revision : "") : library.selected.url
        pending: prefs.wallpaper !== library.panel.initialValues.wallpaper
    }
    Item {
        width: library.width; height: 25
        CoveUi.Ink { height: parent.height; font.weight: Font.DemiBold; text: qsTr("Personal & Theme Wallpapers") }
        CoveUi.CoveButton { anchors.right: parent.right; text: qsTr("Refresh"); enabled: !list.running; onClicked: list.running=true }
    }
    CoveUi.Ink { visible: !!library.error; width: library.width; text: library.error; color: library.prefs.muted }
    Item {
        width: library.width; height: 34
        TextField {
            id: search
            width: parent.width-kind.width-10; height: 34; leftPadding: 11; color: library.prefs.ink
            placeholderText: qsTr("Search wallpapers or themes")
            placeholderTextColor: library.prefs.muted
            background: Rectangle { radius: 11; color: library.prefs.group }
            onTextChanged: library.page=0
        }
        CoveUi.Picker {
            prefs: library.prefs
            id: kind; rightPadding: 26; anchors.right: parent.right; width: 126; height: 34
            model: [qsTr("All"),qsTr("Pictures"),qsTr("Videos"),qsTr("4K and up")]
            onActivated: library.page=0
            background: Rectangle {
                radius: 11; color: library.prefs.group
                border.color: kind.visualFocus ? library.prefs.accent : library.prefs.line
            }
            contentItem: CoveUi.Ink { text: kind.displayText; color: library.prefs.ink; leftPadding: 6 }
            indicator: CoveUi.Chevron { ink: library.prefs.muted; anchors.rightMargin: 8 }
        }
    }
    Item {
        width: library.width; height: 28
        CoveUi.Ink { x: 4; height: 28; text: qsTr("%1 wallpapers").arg(library.filtered.length); color: library.prefs.muted }
        Row {
            anchors.right: parent.right; spacing: 10
            CoveUi.CoveButton { text: "‹"; font.pixelSize: 20; enabled: library.page>0; onClicked: library.page-- }
            CoveUi.Ink { height: 25; text: (library.page+1)+" / "+Math.max(1,Math.ceil(library.filtered.length/9)) }
            CoveUi.CoveButton { text: "›"; font.pixelSize: 20; enabled: (library.page+1)*9<library.filtered.length; onClicked: library.page++ }
        }
    }
    Grid {
        x: 4
        columns: 3; columnSpacing: 12; rowSpacing: 13
        Repeater {
            model: library.shown
            CoveUi.CoveButton {
                id: tile
                required property var modelData
                width: (library.width-32)/3; height: width*0.57+37
                Accessible.name: modelData.name
                onClicked: library.prefs.wallpaper=modelData.path
                contentItem: Item {
                    Picture { id: shot; width: parent.width; height: parent.height-37; row: tile.modelData }
                    Rectangle {
                        anchors.fill: shot; anchors.margins: -3
                        color: "transparent"; radius: 6; border.width: 3; border.color: library.prefs.accent
                        visible: tile.modelData.path===library.prefs.wallpaper
                    }
                    CoveUi.Ink { y: shot.height+5; width: parent.width; text: tile.modelData.name; font.pixelSize: 12; font.capitalization: Font.Capitalize }
                    CoveUi.Ink { y: shot.height+20; width: parent.width; text: (tile.modelData.uhd ? "4K  ·  " : "")+tile.modelData.group; color: library.prefs.muted; font.pixelSize: 11 }
                }
            }
        }
    }
}
