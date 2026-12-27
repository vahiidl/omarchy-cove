pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "ui" as Ui

// Isolated gallery. Only the background panel and sample menu bar are staged.
ShellRoot {
    id: demo
    property bool locked: false
    property var defaults: ({})
    property var history: []
    property alias arrangement: arrangement
    property bool dark: true
    readonly property color ink: dark ? "white" : "#101525"
    readonly property string out: Quickshell.env("HOME")+"/layers/"
    DockOrder { id: arrangement; home: Quickshell.env("HOME"); pins: ["folio","omarchy-browser","omarchy-terminal","omacalc","omawrite","omarchy-agent"] }
    function coveIcon(icon,id) { return Qt.resolvedUrl("icons/"+icon+".svg").toString() }
    PanelWindow {
        anchors { left: true; top: true; right: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        Image { anchors.fill: parent; source: demo.dark?"assets/arc-dark.png":"assets/arc-light.png"; fillMode: Image.PreserveAspectCrop }
        Rectangle {
            id: bar
            width: parent.width; height: 32
            color: demo.dark ? "#66040b20" : "#88ffffff"
            Row {
                x: 16; anchors.verticalCenter: parent.verticalCenter; spacing: 16
                Image { width: 22; height: 22; source: "assets/cove.svg" }
                Ui.Ink { text: "Files"; font.bold: true; color: demo.ink; font.pixelSize: 15; height: 22; verticalAlignment: Text.AlignVCenter }
                Ui.Ink { text: "1     2     3"; font.pixelSize: 14; color: demo.ink; height:22; verticalAlignment: Text.AlignVCenter }
            }
            Row {
                anchors { verticalCenter: parent.verticalCenter; right: parent.right; rightMargin: 16 }
                spacing: 8
                Repeater {
                    model: ["sound","battery","wifi","controls"]
                    Ui.StatusGlyph { required property string modelData; symbol: modelData; ink: demo.ink; level: .85 }
                }
                Ui.Ink { text: "Mon 8 Jun   9:41"; font.pixelSize: 15; color: demo.ink; height: 20; verticalAlignment: Text.AlignVCenter }
            }
        }
        Ui.SystemPanel {
            id: settings
            x: 122; y: 62; width: 820; height: 684
            prefs.devicePage: Component {
                Devices {
                    section: settings.route; prefs: settings.prefs
                    onNavigate: id=>settings.visit(id)
                }
            }
            function refresh(wall=5) {
                load({wallpaper:wall,appearance:demo.dark?1:0,compactStatus:true,wifi:true,tracking:0,scroll:1,padScroll:0.4})
            }
            Component.onCompleted: refresh()
        }
        Rectangle {
            id: controls
            anchors { right: parent.right; rightMargin: 18; top: parent.top; topMargin: 44 }
            width: 394; height: cc.implicitHeight+24
            radius: 25; color: demo.dark?"#f01e2030":"#f5f7faff"; border.color: "#66ffffff"
            ControlCenter { id: cc; x:13; y:12; width:368; quiet:false; studio: ({reduceMotion:true})
                shelf: [{title:"Design notes",value:"Design notes",file:false}]
                ink:demo.ink; placements: ({wifi:true,bluetooth:true,battery:true}) }
        }
    }
    Dock {
        id: dock; host: demo; modelData: Quickshell.screens[0]
        config: ({position:"bottom",visibility:"always",pinned:arrangement.pins})
        options: ({studio:{waveMs:0},dockSize:.62,dockFiles:true,magnification:.75,appearance:demo.dark?1:0})
    }
    // No clock sampling. Only advance once the requested QML frame is saved.
    function grab(item,name,then) {
        if (!item.grabToImage(result=>{
            if (!result.saveToFile(out+name+".png")) throw Error("Failed to save "+name)
            Qt.callLater(then)
        })) { console.error("Could not render "+name); Qt.quit() }
    }
    function find(item,name) {
        if (item.objectName===name) return item
        for (const child of item.children) {
            const match=find(child,name)
            if (match) return match
        }
        return null
    }
    property int step: 0
    property int sample: 0
    readonly property var scenes: [
        ["dark",0,5],["light",0,5],["general",7,5],["about",26,5],
        ["walls",3,5],["draft",3,5,1],["lake",3,1],["follow",3,1,5]
    ]
    function setup() {
        const [name,route,wall,draft]=scenes[step]
        dark=name==="dark"
        settings.refresh(wall)
        settings.visit(route)
        if (draft!==undefined) settings.prefs.wallpaper=draft
        settle.restart()
    }
    Timer { interval: 1150; running: true; onTriggered: demo.setup() }
    Timer {
        id: settle; interval: 420
        onTriggered: {
            const name=demo.scenes[demo.step][0]
            for (const key of ["appearance0","appearance1","detail26","history0","page3","page7","wall1","wall5","apply"]) {
                const item=demo.find(settings,key)
                if (!item?.visible) continue
                const pt=item.mapToItem(settings,item.width/2,item.height/2)
                console.log("TARGET",name,key,pt.x,pt.y)
            }
            demo.grab(settings,name,()=>{
                if (demo.step>1) demo.next()
                else demo.grab(bar,"bar-"+name,()=>demo.grab(controls,"cc-"+name,
                    ()=>demo.grab(dock.galleryLayer,"dock-"+name,demo.next)))
            })
        }
    }
    function next() {
        if (++step<scenes.length) { setup(); return }
        dark=true
        cc.activity=true
        cc.detail=0
        startSweep.start()
    }
    Timer { id: startSweep; interval: 500; onTriggered: demo.slide() }
    function slide() {
        cc.detail=1-Math.pow(1-sample/18,3)
        grab(controls,"slide"+sample,()=>{
            if (++sample<=18) slide()
            else {
                sample=0
                console.log("DOCK",dock.width,dock.height,dock.length,dock.slot,dock.items.length)
                sweep()
            }
        })
    }
    function sweep() {
        const t=sample/168
        dock.waveCenter=(dock.items.length-1)*(.5-.5*Math.cos(t*Math.PI))
        const f=Math.min(1,sample/14,(168-sample)/14)
        dock.spread=dock.iconSize*dock.zoom*.43*f*f*(3-2*f)
        grab(dock.galleryLayer,"wave"+sample,()=>{
            if (++sample<=168) sweep()
            else { console.log("Gallery complete"); Qt.quit() }
        })
    }
}
