import QtQuick
import QtTest
import "../ui"

Item {
    width: 720
    height: 720
    SystemPanel { id: panel; anchors.fill: parent }
    TestCase {
        name: "SystemSettings"
        when: windowShown
        function test_settings() {
            panel.load({tracking:0,scroll:1,padScroll:0.4,left:false,twoFinger:true,natural:false,appearance:1})
            verify(!panel.dirty)
            for(let i=0;i<panel.sections.length;i++) {
                panel.visit(i)
                wait(40)
                compare(panel.history[panel.index],i)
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
