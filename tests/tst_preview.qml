import QtQuick
import QtTest
import "../ui"

Item {
    id: screen
    width: 1180
    height: 820
    Component { id: preview; Desktop { width: 1180; height: 820 } }
    TestCase {
        id: suite
        name: "Cove"
        when: windowShown
        property var desk
        property var prefs
        function init() {
            desk = createTemporaryObject(preview, screen)
            prefs = desk.preferences
            desk.forceActiveFocus()
            wait(25)
        }
        function control(name) {
            const item = findChild(desk, name)
            verify(item !== null && item.visible, "Missing " + name)
            return item
        }
        function click(name) {
            const item = control(name)
            mouseClick(item, item.width/2, item.height/2)
            wait(25)
        }
        function toggle(name) {
            const old = prefs[name]
            click(name)
            compare(prefs[name], !old, name)
        }
        function choose(name, index) {
            const item = control(name)
            item.forceActiveFocus()
            keyClick(Qt.Key_Space)
            tryCompare(item.popup, "visible", true)
            keyClick(Qt.Key_Home)
            for (let i=0; i<index; i++) keyClick(Qt.Key_Down)
            keyClick(Qt.Key_Return)
            tryCompare(item.popup, "visible", false)
            compare(item.currentIndex, index, name)
        }
        function slide(name, prop) {
            const old = prefs[prop]
            control(name).forceActiveFocus()
            keyClick(Qt.Key_Right)
            verify(prefs[prop] > old, name)
        }
        function test_appearance() {
            for (let scheme of [1,2,0]) {
                click("appearance"+scheme)
                compare(prefs.appearance, scheme)
                if (scheme !== 2) compare(prefs.dark, scheme === 1)
                for (let style of [1,2,3,0]) {
                    click("style"+style)
                    compare(prefs.iconStyle, style)
                    compare(prefs.appearance, scheme)
                }
            }
            slide("glass","glass")
            for (let i=0; i<10; i++) {
                click("accent"+i)
                compare(prefs.accentIndex, i)
            }
            choose("highlight",2)
            compare(prefs.highlight,2)
            choose("folder",5)
            compare(prefs.folder,5)
            const view = control("viewport")
            mouseWheel(view,80,120,0,-240)
            tryVerify(() => view.contentY > 0)
            choose("scrollBars",2)
            compare(prefs.scrollBars,2)
        }
        function test_pointer() {
            click("page4")
            slide("tracking","tracking")
            const previous = prefs.tracking
            toggle("natural")
            compare(prefs.padNatural, true)
            choose("secondary",1)
            compare(prefs.secondary,1)
            const demo = control("demo")
            mouseMove(demo,120,75)
            mouseClick(demo,120,75,Qt.RightButton)
            compare(control("pointer").secondaryHit,true)
            mouseWheel(demo,120,75,0,120)
            verify(control("pointer").offset > 0)
            toggle("natural")
            mouseWheel(demo,120,75,0,120)
            compare(control("pointer").offset,0)
            click("tab1")
            slide("scroll","scroll")
            click("tab0")
            click("page5")
            compare(control("tracking").value,previous)
            toggle("tap")
            choose("padSecondary",0)
            compare(prefs.padSecondary,0)
            click("tab1")
            toggle("padNatural")
            compare(prefs.natural,true)
            compare(prefs.padScroll,0.5)
            slide("scroll","padScroll")
        }
        function test_desktop() {
            click("page1")
            slide("dockSize","dockSize")
            slide("magnification","magnification")
            for (const i of [1,2,0]) {
                choose("dockPosition",i)
                compare(prefs.dockPosition,i)
                compare(desk.vertical,i !== 0)
            }
            toggle("hideDock")
            mouseMove(desk,5,5)
            tryCompare(control("dock"),"opacity",0)
            mouseMove(control("dock"),5,5)
            tryCompare(control("dock"),"opacity",1)
            toggle("hideDock")
            toggle("indicators")
            compare(findChild(desk,"photo"),null)
            click("page2")
            for (const k of ["barBackground","seconds","wifi","battery","clock"]) toggle(k)
            verify(!control("seconds").enabled)
            for (const k of ["clock","wifi","battery"])
                verify(!findChild(desk,k+"Status").visible)
            click("page3")
            for (const i of [1,2,0]) {
                click("wall"+i)
                compare(prefs.wallpaper,i)
            }
            click("showDesktop")
            verify(desk.minimized)
            click("dock3")
            verify(!desk.minimized)
            for (const i of [0,1,2,3,4,5,6]) {
                click("dock"+i)
                compare(desk.section,i===6 ? 3 : i)
            }
        }
        function test_statusAndWalls() {
            click("page2")
            toggle("dateVisible")
            toggle("time24")
            compare(control("clockStatus").text, "20:11")
            toggle("seconds")
            compare(control("clockStatus").text, "20:11:24")
            toggle("battery")
            verify(!control("percentage").enabled)
            for (const key of ["settings"]) {
                toggle(key+"Icon")
                verify(!findChild(desk,key+"Status").visible)
            }
            click("page3")
            click("wall5")
            verify(prefs.image.toString().endsWith("arc-light.png"))
            prefs.appearance = 1
            verify(prefs.image.toString().endsWith("arc-dark.png"))
            click("wall3")
            verify(prefs.image.toString().endsWith("arc-light.png"))
            click("wall4")
            prefs.appearance = 0
            verify(prefs.image.toString().endsWith("arc-dark.png"))
        }
        function test_navigation() {
            const search = control("search")
            keyClick(Qt.Key_F,Qt.ControlModifier)
            tryCompare(search,"activeFocus",true)
            search.text = "<img src='invalid'>"
            verify(!findChild(desk,"page0").visible)
            search.text = "moU"
            keyClick(Qt.Key_Return)
            compare(desk.section,4)
            compare(search.text,"")
            click("history0")
            compare(desk.section,0)
            click("history1")
            compare(desk.section,4)
            keyClick(Qt.Key_Left,Qt.AltModifier)
            compare(desk.section,0)
            keyClick(Qt.Key_Right,Qt.AltModifier)
            compare(desk.section,4)
            click("light2")
            verify(desk.zoomed)
            click("light2")
            click("light1")
            verify(desk.minimized)
            click("restore")
            click("light0")
            verify(!desk.opened)
            click("restore")
            verify(desk.opened)
            const panel = control("settings")
            const x = panel.x
            mouseDrag(panel,420,12,65,0)
            verify(panel.x > x)
        }
        SignalSpy { id: exitSpy; target: suite.desk; signalName: "exitRequested" }
        function test_exit() {
            exitSpy.clear()
            keyClick(Qt.Key_Escape)
            compare(exitSpy.count,1)
            exitSpy.clear()
            click("highlight")
            tryCompare(control("highlight").popup,"visible",true)
            keyClick(Qt.Key_Escape)
            compare(exitSpy.count,0)
            tryCompare(control("highlight").popup,"visible",false)
            keyClick(Qt.Key_Escape)
            compare(exitSpy.count, 1)
            click("exit")
            compare(exitSpy.count, 2)
        }
        function test_focusScroll() {
            desk.height = 520
            const view = control("viewport")
            mouseClick(control("settings"), 275,220)
            verify(!desk.minimized)
            control("folder").forceActiveFocus()
            keyClick(Qt.Key_Tab)
            tryVerify(() => control("scrollBars").activeFocus)
            verify(view.contentY > 0)
            control("appearance0").forceActiveFocus()
            verify(view.contentY < 10)
        }
        function test_compact() {
            desk.width = 420
            desk.height = 420
            verify(control("settings").compact)
            choose("compactPage",4)
            compare(desk.section,4)
            // Let the compact picker finish dismissing before sending a pointer event.
            waitForRendering(control("tab1"),250)
            click("tab1")
            compare(control("pointer").tab,1)
            slide("scroll","scroll")
        }
        function test_spaces() {
            const spaces = desk.spaces
            compare(spaces.count,1)
            keyClick(Qt.Key_Up,Qt.ControlModifier)
            compare(spaces.overview,true)
            verify(!findChild(desk,"remove0").visible)
            click("add")
            compare(spaces.count,2)
            compare(spaces.current,0)
            click("space1")
            compare(spaces.current,1)
            verify(!spaces.overview)
            verify(!findChild(desk,"settings").visible)
            keyClick(Qt.Key_Left,Qt.ControlModifier)
            compare(spaces.current,0)
            verify(control("settings").visible)
            keyClick(Qt.Key_Right,Qt.ControlModifier)
            compare(spaces.current,1)
            click("dock1")
            compare(spaces.current,0)
            toggle("followWindow")
            keyClick(Qt.Key_Right,Qt.ControlModifier)
            click("dock3")
            compare(spaces.windowSpace,1)
            click("wall2")
            compare(prefs.wallpaper,2)
            click("mission")
            click("space0")
            compare(prefs.wallpaper,5)
            click("mission")
            mouseMove(control("space1"),15,15)
            click("remove1")
            compare(spaces.count,1)
            compare(spaces.windowSpace,0)
            keyClick(Qt.Key_Escape)
            verify(!spaces.overview)
            verify(control("settings").visible)
            compare(desk.section,3)
        }
        function test_moveWindow() {
            click("mission")
            click("add")
            const win = control("overviewWindow")
            const target = control("space1")
            const to = target.mapToItem(desk,target.width/2,target.height/2)
            const from = win.mapToItem(desk,win.width/2,win.height/2)
            mouseDrag(desk,from.x,from.y,to.x-from.x,to.y-from.y,Qt.LeftButton,Qt.NoModifier,20)
            compare(desk.spaces.windowSpace,1)
            verify(!findChild(desk,"settings").visible)
            click("space1")
            verify(control("settings").visible)
            compare(control("settings").scale,1)
            click("page5")
            compare(desk.section,5)
        }
        function test_spaceMotion() {
            desk.motion = 120
            desk.spaces.add()
            desk.spaces.select(1)
            tryVerify(() => !findChild(desk,"settings").visible)
            desk.spaces.select(0)
            const panel = control("settings")
            tryVerify(() => Math.abs(panel.mapToItem(desk,0,0).x - panel.x) < 1)
            desk.spaces.select(1)
            desk.spaces.overview = true
            desk.spaces.select(0)
            desk.spaces.overview = false
            compare(control("settings").scale,1)
            compare(panel.mapToItem(desk,0,0).x,panel.x)
        }
        function test_spaceLimit() {
            const spaces = desk.spaces
            desk.width = 420
            click("mission")
            for (let i=1; i<=15; ++i) click("add")
            verify(!control("add").enabled)
            spaces.add()
            compare(spaces.count,16)
            click("space15")
            compare(spaces.current,15)
            spaces.remove(0)
            compare(spaces.current,14)
            spaces.remove(14)
            compare(spaces.current,13)
            for (let i=0; i<20; ++i) spaces.remove(0)
            compare(spaces.count,1)
            compare(spaces.current,0)
        }
        function test_historyBound() {
            for (let i=0; i<120; ++i) desk.visit(i % 6)
            compare(desk.history.length,48)
            desk.step(-1)
            desk.visit(0)
            compare(desk.cursor,desk.history.length-1)
        }
    }
}
