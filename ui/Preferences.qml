import QtQuick

// Created once per preview. No persistence or access to the compositor.
QtObject {
    property var trayItems: []
    property var menuWidgets: []
    property var studio: ({})
    function customize(key,value) {
        const s=Object.assign({},studio)
        s[key]=value
        studio=s
    }
    function customizeEntry(key,name,value) {
        if (!name || ["__proto__","prototype","constructor"].includes(name)) return
        const entries=Object.assign({},studio[key] || {})
        if (value==="" || value===null) {
            if (!Object.prototype.hasOwnProperty.call(entries,name)) return
            delete entries[name]
        }
        else entries[name]=value
        customize(key,entries)
    }
    property bool live: false
    property Component devicePage: null
    property var savedProfiles: []
    property var recent: []
    property var pageNames: []
    property var controls: []
    property var extra: ({})
    property Component libraryPage: null
    property int lockAfter: 300
    property int saverAfter: 150
    function setExtra(key,value) {
        const updated = Object.assign({},extra)
        updated[key] = value
        extra = updated
    }
    property int rounding: 15
    property int border: 2
    property int lastBorder: 2
    property bool highlightWindow: true
    onBorderChanged: {
        if (border > 0) lastBorder = border
        highlightWindow = border > 0
    }
    onHighlightWindowChanged: border = highlightWindow ? lastBorder : 0
    property bool shadows: true
    property int motion: 0
    property int appearance: 0
    property real glass: 0.5
    property int accentIndex: 0
    property int highlight: 0
    property int folder: 0
    property int iconStyle: 0
    property int scrollBars: 0
    readonly property Spaces spaces: Spaces {}
    property var wallpaper: spaces.wallpaper
    property bool followWindow: true
    property real tracking: 0.35
    property bool natural: true
    property bool padNatural: true
    property bool tap: false
    property int secondary: 0
    property int padSecondary: 1
    property real scroll: 0.5
    property real padScroll: 0.5
    property int dockPosition: 0
    property real dockSize: 0.44
    property real magnification: 0.62
    property bool hideDock: false
    property bool dockBadges: true
    property bool dockDownloads: true
    property bool dockTrash: true
    property bool desktopWidgets: false
    property bool hotCorner: false
    property bool overviewGesture: false
    property int dockScope: 0
    property int downloadsView: 0
    property bool weatherWidget: false
    property bool wifiActive: false
    property bool bluetoothActive: false
    property bool batteryActive: false
    property bool displayIconActive: false
    property bool soundIconActive: false
    property bool autoAppearance: false
    property bool wallpaperClick: false
    property bool windowPreviews: true
    property bool separatePins: false
    property bool indicators: true
    property bool noticeBodies: false
    property bool noticeHistory: false
    property int windowLayout: 0
    property int defaultLayout: 1
    property int barStyle: 0
    property bool barBackground: false
    property bool clock: true
    property bool seconds: false
    property bool compactStatus: !live
    property bool percentage: false
    property bool settingsIcon: true
    property bool time24: false
    property bool dateVisible: true
    property bool battery: true
    property bool wifi: !live
    property bool bluetooth: false
    property bool displayIcon: false
    property bool soundIcon: false

    readonly property SystemPalette systemColors: SystemPalette {}
    readonly property bool dark: appearance === 1 ||
        (appearance === 2 && systemColors.window.hslLightness < 0.5)
    readonly property var colors: ["#006de2", "#007aff", "#9d40ad", "#ef4796", "#eb343d",
        "#ff8512", "#ffc529", "#57b942", "#929296", "#96a6d7"]
    readonly property var names: [qsTr("Automatic"), qsTr("Blue"), qsTr("Purple"), qsTr("Pink"),
        qsTr("Red"), qsTr("Orange"), qsTr("Yellow"), qsTr("Green"), qsTr("Graphite"), qsTr("Periwinkle")]
    readonly property var pictures: ["gold", "lake", "coast", "arc-light", "arc-dark", dark ? "arc-dark" : "arc-light"]
    readonly property var titles: [qsTr("Gold"), qsTr("Lake"), qsTr("Coast"), qsTr("Arc Light"), qsTr("Arc Dark"), qsTr("Arc · Follow Appearance")]
    // Thumbnail-only surfaces must never synchronously decode the 4K original.
    readonly property url preview: typeof wallpaper==="string" ? image : Qt.resolvedUrl("../assets/previews/"+pictures[wallpaper]+".jpg")
    readonly property url image: typeof wallpaper==="string" ? "file://"+wallpaper : Qt.resolvedUrl("../assets/" + pictures[wallpaper] + ".png")
    readonly property color accent: studio.accent || colors[accentIndex]
    function linear(c) { return c<=.04045 ? c/12.92 : Math.pow((c+.055)/1.055,2.4) }
    readonly property real luminance: .2126*linear(accent.r)+.7152*linear(accent.g)+.0722*linear(accent.b)
    readonly property color accentText: luminance>.179 ? "black" : "white"
    readonly property color ink: studio.contrast ? (dark ? "white" : "black") : dark ? "#f5f5f7" : "#1d1d1f"
    readonly property color muted: studio.contrast ? ink : dark ? "#bcbcc3" : "#636366"
    readonly property color panel: dark ? "#242427" : "#ffffff"
    readonly property color sidebar: dark ? "#303034" : "#ededee"
    readonly property color group: dark ? "#323235" : "#f7f7f8"
    readonly property color line: studio.contrast ? Qt.alpha(ink,.55) : dark ? "#24ffffff" : "#10000000"
    readonly property color track: dark ? "#59595d" : "#dfdfe2"
}
