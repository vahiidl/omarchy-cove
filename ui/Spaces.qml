import QtQuick

// Preview only. Each desktop owns its wallpaper. Settings is the only window.
QtObject {
    property bool overview: false
    property int current: 0
    property int windowSpace: 0
    property var backgrounds: [5]
    readonly property int count: backgrounds.length
    readonly property int limit: 16
    readonly property int wallpaper: backgrounds[current] ?? 0

    function setWallpaper(index) {
        const next = backgrounds.slice()
        next[current] = index
        backgrounds = next
    }
    function add() {
        if (count < limit) backgrounds = backgrounds.concat(wallpaper)
    }
    signal switching(int previous, int destination)
    function select(index) {
        if (index < 0 || index >= count || index === current) return
        if (!overview) switching(current, index)
        current = index
    }
    function remove(index) {
        if (count <= 1 || index < 0 || index >= count) return
        // Preserve other desktops' identities. Move orphaned windows to a neighbour.
        function remaining(old) {
            if (old === index) return Math.max(0, index - 1)
            return old > index ? old - 1 : old
        }
        current = remaining(current)
        windowSpace = remaining(windowSpace)
        backgrounds = backgrounds.filter((value, i) => i !== index)
    }
}
