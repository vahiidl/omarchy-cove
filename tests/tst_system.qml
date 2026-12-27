pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "../ui"
import "../ui/Hubs.js" as Hubs

Item {
    width: 720
    height: 720
    SystemPanel { id: panel; anchors.fill: parent }
    Component {
        id: mockDevices
        Item {
            implicitHeight: 45
            property bool writing: false
            function linkFor(route) { return route===26 ? about : null }
            CoveButton {
                id: about
                objectName: "aboutLink"
                visible: panel.route===7
                text: "About"
                onClicked: panel.visit(26)
            }
        }
    }
    TestCase {
        name: "SystemSettings"
        when: windowShown
        function test_organization() {
            panel.load({tracking:0,scroll:1,padScroll:0.4,studio:{contrast:false}})
            const seen=new Set()
            for (const id of Hubs.owners) {
                verify(findChild(panel,"page"+id)!==null)
                verify(!seen.has(id))
                seen.add(id)
                for (const group of Hubs.details[id] || []) {
                    for (const topic of group) {
                        verify(!seen.has(topic))
                        seen.add(topic)
                        panel.visit(topic)
                        compare(panel.section,id)
                        compare(panel.route,topic)
                    }
                }
            }
            compare(seen.size,panel.sections.filter(t=>!!t).length)
            for (const id of [18,21,41]) {
                panel.visit(id)
                compare(panel.section,7)
                compare(panel.route,7)
            }
            const search=findChild(panel,"search")
            for (const [term,id] of [["tap",5],["date",2],["dock",1],["desktop",1],["reduce motion",8],["stage manager",33],["Wi-Fi",10],["wifi",10],["Network",29],["Activity Monitor",17],["Storage",7],["Default Apps",33]]) {
                search.text=term
                search.accepted()
                compare(panel.section,id)
                compare(search.text,"")
            }
            compare(panel.route,22)
            panel.moveHistory(-1)
            compare(panel.route,28)
            compare(panel.section,7)
            const picker=findChild(panel,"compactPage")
            compare(picker.count,Hubs.owners.length)
            for (let i=0;i<picker.count;i++) compare(picker.textAt(i),panel.sections[Hubs.owners[i]])
            verify(!panel.dirty)
            panel.prefs.customize("contrast",true)
            verify(panel.dirty)
            panel.prefs.customize("contrast",false)
            verify(!panel.dirty)
            panel.prefs.customizeEntry("names","1","")
            verify(!panel.dirty)
            panel.busy=true
            panel.visit(0)
            panel.moveHistory(1)
            compare(panel.section,7)
            panel.busy=false
        }
        function test_focus_after_back() {
            panel.load({tracking:0,scroll:1,padScroll:0.4})
            panel.prefs.devicePage=mockDevices
            try {
                panel.visit(7)
                const link=findChild(panel,"aboutLink")
                const back=findChild(panel,"history0")
                wait(40)
                mouseClick(link)
                compare(panel.route,26)
                mouseClick(back)
                tryCompare(link,"visible",true)
                wait(40)
                verify(!link.visualFocus)
                mouseClick(link)
                compare(panel.route,26)
                wait(25)
                keyClick(Qt.Key_Left,Qt.AltModifier)
                tryCompare(panel,"route",7)
                wait(50)
                tryCompare(link,"visualFocus",true)
                keyClick(Qt.Key_Return)
                compare(panel.route,26)
                mouseClick(back)
                wait(40)
                compare(panel.route,7)
                verify(!link.visualFocus)
            } finally { panel.prefs.devicePage=null }
        }
        function test_local_pages() {
            panel.load({tracking:0,scroll:1,padScroll:0.4,appearance:1,wallpaper:5})
            panel.visit(0)
            const appearance=findChild(panel,"appearance0")
            verify(appearance.visible)
            verify(panel.prefs.preview.toString().endsWith("/previews/arc-dark.jpg"))
            panel.visit(1)
            const size=findChild(panel,"dockSize")
            verify(!appearance.visible && size.visible)
            panel.visit(2)
            const menu=findChild(panel,"barStyle")
            verify(!size.visible && menu.visible)
            panel.visit(0)
            compare(findChild(panel,"appearance0"),appearance)
            panel.visit(1)
            compare(findChild(panel,"dockSize"),size)
            panel.visit(2)
            compare(findChild(panel,"barStyle"),menu)
            verify(!panel.dirty)
        }
        function test_detail_history() {
            panel.load({tracking:0,scroll:1,padScroll:0.4,studio:{}})
            panel.visit(7)
            panel.prefs.dockSize=.91
            panel.visit(28)
            const title=findChild(panel,"pageTitle")
            compare(title.text,"Storage")
            compare(findChild(panel,"compactPage").displayText,"Storage")
            findChild(panel,"history0").click()
            compare(title.text,"General")
            findChild(panel,"history1").click()
            compare(title.text,"Storage")
            keyClick(Qt.Key_Escape)
            compare(panel.route,7)
            panel.visit(26)
            verify(!findChild(panel,"history1").enabled)
            compare(title.text,"About")
            compare(panel.changes().dockSize,.91)
            for (let i=0;i<60;i++) panel.visit(i%2 ? 28 : 7)
            compare(panel.history.length,48)
            compare(panel.positions.length,48)
            panel.moveHistory(-1)
            compare(panel.route,7)
            panel.load(panel.initialValues)
        }
        function test_review() {
            panel.load({tracking:0,scroll:1,padScroll:0.4,studio:{}})
            panel.prefs.customize("reduceMotion",true)
            compare(panel.details()[0].previous,"Off")
            panel.prefs.customize("reduceMotion",false)
            panel.prefs.customize("attention",true)
            verify(!panel.dirty)
            panel.prefs.customizeEntry("names","2","Studio")
            panel.prefs.customizeEntry("names","2","")
            verify(!panel.dirty)
            panel.prefs.customize("menuModes",{"t:Steam":"drawer"})
            compare(panel.details()[0].label,"Menu bar · Steam")
            compare(panel.details()[0].next,"Drawer")
            panel.load(panel.initialValues)
            panel.prefs.dockSize=.53
            compare(panel.details()[0].next,"53%")
            panel.load(panel.initialValues)
        }
        function test_swatch() {
            panel.load({tracking:0,scroll:1,padScroll:0.4,studio:{accent:"#aa0000"}})
            panel.visit(0)
            const swatch=findChild(panel,"accent3")
            swatch.click()
            compare(panel.prefs.studio.accent,"")
            compare(panel.prefs.accentIndex,3)
        }
        function test_settings() {
            panel.load({tracking:0,scroll:1,padScroll:0.4,left:false,twoFinger:true,natural:false,appearance:1})
            verify(!panel.dirty)
            for (const i of Hubs.owners) {
                panel.visit(i)
                wait(40)
                compare(panel.section,i)
            }
            panel.visit(0)
            wait(25)
            panel.visit(15)
            wait(25)
            const viewport = findChild(panel,"viewport")
            compare(viewport.contentY,0)
            verify(viewport.contentHeight < 200)
            panel.visit(2)
            wait(25)
            const style=findChild(panel,"barStyle")
            verify(style.visible)
            compare(style.currentIndex,0)
            style.activated(1)
            compare(panel.changes().barStyle,1)
            panel.load(panel.initialValues)
            verify(!panel.dirty)
            panel.visit(6)
            wait(30)
            verify(findChild(panel,"windowLayout").visible)
            verify(findChild(panel,"defaultLayout").visible)
            panel.prefs.windowLayout = 1
            compare(panel.changes().windowLayout,1)
            panel.load(panel.initialValues)
            panel.prefs.rounding = 12
            compare(panel.changes().rounding,12)
            compare(panel.details()[0].next,"12")
            compare(panel.details()[0].previous,"15")
            const review=findChild(panel,"review")
            mouseClick(review,review.width/2,review.height/2)
            tryVerify(()=>findChild(panel,"reviewDialog").visible)
            keyClick(Qt.Key_Escape)
            tryVerify(()=>!findChild(panel,"reviewDialog").visible)
            compare(Object.keys(panel.changes()).length,1)
            panel.load(panel.initialValues)
            verify(!panel.dirty)
            panel.visit(4)
            wait(30)
            const natural = findChild(panel,"natural")
            mouseClick(natural,natural.width/2,natural.height/2)
            compare(panel.changes().natural,true)
            panel.visit(3)
            wait(30)
            const wall = findChild(panel,"wall2")
            mouseClick(wall,30,30)
            compare(panel.changes().wallpaper,2)
            compare(panel.changes().natural,true)
        }
    }
}
