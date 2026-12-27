import QtQuick

// Clip local artwork without a shader dependency on software-rendered desktops.
// All Cove originals share the same 16:9 aspect ratio.
Canvas {
    id: photo
    required property url source
    property int radius: 12
    property bool roundBottom: true
    property url loaded
    function updateSource() {
        if (loaded.toString()) unloadImage(loaded)
        loaded = source
        loadImage(loaded, Qt.size(720,405))
        // Cache hits can complete synchronously without another imageLoaded.
        if (isImageLoaded(loaded)) requestPaint()
    }
    onSourceChanged: if (available) updateSource()
    onAvailableChanged: if (available) updateSource()
    onImageLoaded: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        if (!isImageLoaded(loaded) || !width || !height) return
        const ctx = getContext("2d")
        ctx.reset()
        ctx.beginPath()
        ctx.roundedRect(0,0,width,height + (roundBottom ? 0 : radius),radius,radius)
        ctx.clip()
        const scale = Math.max(width/16, height/9)
        const w = 16 * scale
        const h = 9 * scale
        ctx.drawImage(loaded, (width-w)/2, (height-h)/2, w, h)
    }
}
