pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

// One sampler per session, regardless of attached outputs.
Item {
    id: shared
    required property var studio
    required property bool weather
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
        repeat: true; interval: 3000; running: !!shared.studio.resources; triggeredOnStart: true
        onTriggered: {
            stat.reload(); mem.reload(); net.reload()
            const ticks=stat.text().split("\n")[0].trim().split(/\s+/).slice(1,9).map(Number)
            if (ticks.length<5) return
            const total=ticks.reduce((a,b)=>a+b,0), idle=ticks[3]+ticks[4]
            const ram=mem.text(), size=Number(/MemTotal:\s+(\d+)/.exec(ram)?.[1])
            const free=Number(/MemAvailable:\s+(\d+)/.exec(ram)?.[1])
            const bytes=net.text().split("\n").filter(l=>l.includes(":") && !l.includes("lo:")).reduce((sum,line)=>{
                const data=line.split(":")[1].trim().split(/\s+/)
                return sum+Number(data[0])+Number(data[8])
            },0)
            const now=Date.now(), p=shared.previous
            if (p && total>p.total) {
                shared.cpu=shared.cpu.slice(-39).concat(Math.max(0,1-(idle-p.idle)/(total-p.total)))
                shared.memory=shared.memory.slice(-39).concat(size ? 1-free/size : 0)
                shared.network=shared.network.slice(-39).concat(Math.max(0,(bytes-p.bytes)/Math.max(1,now-p.now)/1048.576))
            }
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
        command: ["python3","-B",decodeURIComponent(Qt.resolvedUrl("settings_data.py").toString().replace(/^(file|qs):\/\//,"")),"agenda"]
        stdout: StdioCollector { onStreamFinished: { try { shared.agenda=JSON.parse(text) } catch(e) { shared.agenda=[] } } }
    }
    Timer { interval: 60000; running: !!shared.studio.agenda; triggeredOnStart: true; repeat: true; onTriggered: events.running=true }
}
