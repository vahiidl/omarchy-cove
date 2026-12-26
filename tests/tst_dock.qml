import QtQuick
import QtTest
import "../ui"
import "../ui/DockModel.js" as Model

Item {
    width: 500; height: 500
    Item {
        x: 50; y: 50
        width: track.vertical ? 66 : 236
        height: track.vertical ? 236 : 66
        DockTrack {
            id: track
            slot: 54
            vertical: false
            items: ["cove-launchpad","a","b","c"].map(id=>({id,entry:true}))
            pins: ["a","missing","b","c"]
            busy: false
        }
    }
    SignalSpy { id: clicks; target: track; signalName: "activate" }
    SignalSpy { id: drops; target: track; signalName: "reorder" }
    TestCase {
        name: "DockDrag"
        when: windowShown
        function init() {
            clicks.clear()
            drops.clear()
            track.vertical = false
            track.busy = false
            track.pins = ["a","missing","b","c"]
        }
        function test_clicks() {
            for (const button of [Qt.LeftButton, Qt.MiddleButton, Qt.RightButton]) {
                mousePress(track,127,69,button)
                mouseRelease(track,129,69,button)
            }
            compare(clicks.count,3)
            compare(clicks.signalArguments[1][2],true)
            compare(clicks.signalArguments[2][1],Qt.RightButton)
            compare(drops.count,0)
        }
        function test_ignore_edges() {
            for (const vertical of [false,true]) {
                track.vertical=vertical
                for (const pos of [38,262,275,302]) {
                    mouseClick(track, vertical ? 64 : pos, vertical ? pos : 64, Qt.RightButton)
                }
            }
            compare(clicks.count,0)
        }
        function test_reorder() {
            mouseDrag(track,127,69,108,0,Qt.LeftButton)
            compare(drops.count,1)
            compare(drops.signalArguments[0][0].pins,["b","missing","c","a"])
            track.vertical = true
            mouseDrag(track,69,235,0,-108,Qt.LeftButton)
            compare(drops.count,2)
            compare(drops.signalArguments[1][0].pins,["c","missing","a","b"])
            compare(clicks.count,0)
        }
        function test_cancel() {
            mousePress(track,127,69)
            mouseMove(track,181,69)
            verify(track.dragging)
            track.pins=["a","b","c"]
            mouseRelease(track,181,69)
            mouseDrag(track,127,69,54,170)
            mouseDrag(track,127,69,14,0)
            compare(clicks.count,0)
            compare(drops.count,0)
        }
        function test_remove() {
            mouseDrag(track,127,69,0,-134,Qt.LeftButton)
            compare(drops.count,1)
            compare(drops.signalArguments[0][0].pins,["missing","b","c"])
            compare(drops.signalArguments[0][0].undo.pins,track.pins)
            compare(clicks.count,0)
        }
        function test_order() {
            const ids=["cove-launchpad","a","b","run","temp"]
            compare(Model.drop(ids,["a","b"],3,1,true).pins,["run","a","b"])
            compare(Model.drop(ids,["a","b"],3,1,false).pins,["a","b"])
            compare(Model.drop(ids,["a","b"],4,3,true).pins,["a","b"])
            compare(Model.drop(ids,["a","b"],0,2,false).appsIndex,2)
            compare(Model.ordered([{id:"a"},{id:"b"},{id:"new"}],["closed","b","a"]).map(i=>i.id),["b","a","new"])
        }
    }
}
