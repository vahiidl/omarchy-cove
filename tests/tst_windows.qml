import QtQuick
import QtTest
import "../ui"
import "../ui/WindowModel.js" as Windows
import "../ui/DockModel.js" as Dock

Item {
    width: 752; height: 720
    SystemPanel { id: panel; anchors.fill: parent }
    SignalSpy { id: zoom; target: panel; signalName: "zoom" }
    SignalSpy { id: minimize; target: panel; signalName: "minimize" }
    SignalSpy { id: closed; target: panel; signalName: "dismiss" }
    TestCase {
        name: "DesktopWindows"
        when: windowShown
        function client(id) {
            return {address:"fc123", workspace:{id}, wayland:{appId:"org.quickshell"}, title:"Cove System Settings",
                monitor:{name:"screen",lastIpcObject:{reserved:[0,26,0,62]}},lastIpcObject:{pid:13}}
        }
        function test_lights() {
            panel.load({tracking:0,scroll:1,padScroll:0.4})
            panel.prefs.dockSize=.1
            for (const i of [1,2,0]) mouseClick(findChild(panel,"light"+i),11,11)
            compare(zoom.count,1); compare(minimize.count,1); compare(closed.count,0)
            tryVerify(()=>findChild(panel,"discardDialog").visible)
            mouseClick(findChild(panel,"keepEditing"))
            tryVerify(()=>!findChild(panel,"discardDialog").visible)
            compare(closed.count,0)
            mouseClick(findChild(panel,"light0"),11,11)
            tryVerify(()=>findChild(panel,"discardDialog").visible)
            mouseClick(findChild(panel,"discard"))
            compare(closed.count,1)
            verify(panel.dirty)
            panel.visit(1)
            const scope=findChild(panel,"dockScope")
            compare(scope.currentIndex,0)
            scope.activated(1)
            compare(panel.changes().dockScope,1)
        }
        function test_address() {
            const c=client(2)
            compare(Windows.settingsClient([c],13,"screen"),c)
            verify(!Windows.settingsClient([c],14,"screen"))
            compare(Windows.address(c),"0xfc123")
            verify(Windows.commands(c,"zoom")[0].includes('window = "address:0xfc123"'))
            const moves=Windows.commands(c,"br",{x:1920,y:0,width:2560,height:1440})
            verify(moves[1].includes("x = 1268, y = 664"))
            verify(moves[2].includes("x = 3206, y = 708"))
            c.address="a\")"
            compare(Windows.commands(c,"zoom"),[])
            compare(Windows.nextSpace(13,[11,13,14]),12)
        }
        function test_group_order() {
            const windows=[{address:"a"},{address:"c",activated:true},{address:"b"}]
            compare(Windows.byRecency(windows,["b","c"]).map(w=>w.address),["c","b","a"])
            compare(windows[0].address,"a")
        }
        function test_mixed_outputs() {
            const c=client(1)
            const s={x:-1280.5,y:-40,width:1280,height:960}
            verify(Windows.commands(c,"left",s)[2].includes("x = -1274, y = -8"))
            c.monitor.lastIpcObject.reserved=[0,0,-12,0]
            compare(Windows.commands(c,"right",s),[])
            c.wayland=null
            for (const id of ["org.mozilla.firefox","electron","XTerm"]) {
                c.lastIpcObject={class:id}
                verify(Windows.visible(c,1,false))
                c.lastIpcObject.mapped=false
                verify(!Windows.visible(c,1,true))
            }
        }
        function test_scope() {
            const c=client(2)
            verify(!Windows.visible(c,1,false))
            verify(Windows.visible(c,2,false))
            verify(Windows.visible(c,1,true))
            c.lastIpcObject.hidden=true
            verify(!Windows.visible(c,2,true))
            c.workspace={id:-1,name:"special:minimized"}
            c.lastIpcObject.tags=["omarchy-minimized-from-2"]
            verify(!Windows.visible(c,1,false))
            verify(Windows.visible(c,2,false))
            verify(Windows.visible(c,1,true))
            c.workspace.name="special:scratchpad"
            verify(!Windows.visible(c,2,true))
            c.workspace={id:2}
            c.lastIpcObject={class:"XWayland"}
            c.wayland=null
            verify(Windows.visible(c,2,false))
            c.workspace=null
            verify(!Windows.visible(c,2,true))
        }
        function test_multiple() {
            const list=Dock.expand([{id:"app",windows:[{address:"a"},{address:"b",title:"Extra"}]}])
            compare(list.length,2)
            compare(list[1].name,"Extra"); compare(list[1].windows[0].address,"b")
            verify(!list[1].entry)
            const drop=Dock.removal(["app","cove-launchpad","window:b"],["app"],0)
            compare(drop.pins,[]); compare(drop.undo.pins,["app"]); compare(drop.undo.appsIndex,1)
        }
    }
}
