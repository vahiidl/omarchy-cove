pragma ComponentBehavior: Bound
import QtQuick
import "ui/Backend.js" as Backend
import Quickshell
import Quickshell.Io

// One sampler per session, regardless of attached outputs.
Item {
    id: shared
    required property var studio
    required property bool weather
    property bool statusMonitor: false
    property bool failed: false
    readonly property bool sampling: statusMonitor || !!studio.resources
    readonly property bool nativeSampling: sampling && Backend.useBlood && !failed
    function push(cpuLevel,ramLevel,rate) {
        const keep=studio.resources ? 40 : 1
        cpu=cpu.concat(cpuLevel).slice(-keep)
        memory=memory.concat(ramLevel).slice(-keep)
        if (studio.resources) network=network.concat(rate).slice(-keep)
    }
    readonly property bool graphs: !!studio.resources
    onNativeSamplingChanged: if (sampler) sampler.running=nativeSampling
    onGraphsChanged: if (sampler?.running) {
        sampler.reconfigure=true
        sampler.running=false
    }
    Process {
        id: sampler
        property bool reconfigure: false
        command: [decodeURIComponent(Qt.resolvedUrl("cove-native").toString().replace(/^(file|qs):\/\//,"")),
                  "status",shared.studio.resources ? "graphs" : "bar"]
        Component.onCompleted: running=shared.nativeSampling
        stdout: SplitParser {
            onRead: line=>{
                try {
                    const sample=JSON.parse(line)
                    if ([sample.cpu,sample.memory,sample.network].every(Number.isFinite))
                        shared.push(sample.cpu,sample.memory,sample.network)
                } catch (e) { shared.failed=true }
            }
        }
        onExited: {
            if (reconfigure) {
                reconfigure=false
                Qt.callLater(()=>sampler.running=shared.nativeSampling)
            } else if (shared.nativeSampling) shared.failed=true
        }
    }
    property string forecast: qsTr("Updating weather…")
    property var agenda: []
    property var cpu: []
    property var memory: []
    property var network: []
    property var previous: null
    FileView { id: stat; path: "/proc/stat"; preload: false; printErrors: false; blockAllReads: true }
    FileView { id: mem; path: "/proc/meminfo"; preload: false; printErrors: false; blockAllReads: true }
    FileView { id: net; path: "/proc/net/dev"; preload: false; printErrors: false; blockAllReads: true }
    Timer {
        repeat: true; interval: shared.studio.resources ? 3000 : 5000
        running: shared.sampling && !shared.nativeSampling; triggeredOnStart: true
        onTriggered: {
            stat.reload(); mem.reload()
            if (shared.studio.resources) net.reload()
            const ticks=stat.text().split("\n")[0].trim().split(/\s+/).slice(1,9).map(Number)
            if (ticks.length<5) return
            const total=ticks.reduce((a,b)=>a+b,0), idle=ticks[3]+ticks[4]
            const ram=mem.text(), size=Number(/MemTotal:\s+(\d+)/.exec(ram)?.[1])
            const free=Number(/MemAvailable:\s+(\d+)/.exec(ram)?.[1])
            const bytes=!shared.studio.resources ? 0 : net.text().split("\n").filter(l=>l.includes(":") && !l.includes("lo:")).reduce((sum,line)=>{
                const data=line.split(":")[1].trim().split(/\s+/)
                return sum+Number(data[0])+Number(data[8])
            },0)
            const now=Date.now(), p=shared.previous
            shared.push(p && total>p.total ? Math.max(0,1-(idle-p.idle)/(total-p.total)) : 0,
                        size ? 1-free/size : 0,p ? Math.max(0,(bytes-p.bytes)/Math.max(1,now-p.now)/1048.576) : 0)
            shared.previous={total,idle,bytes,now}
        }
    }
    Process {
        id: readWeather
        command: ["omarchy-weather-status"]
        stdout: StdioCollector { onStreamFinished: shared.forecast=text.trim().slice(0,120) || qsTr("Weather unavailable") }
    }
    Timer { interval: 1800000; running: shared.weather; triggeredOnStart: true; repeat: true; onTriggered: readWeather.running=true }
    Process {
        id: events
        command: Backend.read(decodeURIComponent(Qt.resolvedUrl("settings_data.py").toString().replace(/^(file|qs):\/\//,"")),"agenda")
        stdout: StdioCollector { onStreamFinished: { try { shared.agenda=JSON.parse(text) } catch(e) { shared.agenda=[] } } }
    }
    Timer { interval: 60000; running: !!shared.studio.agenda; triggeredOnStart: true; repeat: true; onTriggered: events.running=true }
}
