pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "../ui"

Item {
    width: 420; height: 320
    Preferences { id: style }
    Picker {
        id: choice
        x: 180; y: 80; width: 216; height: 30
        prefs: style
        model: ["DHCP","Cloudflare","Google","AliDNS"]
        property int committed: -1
        onActivated: i=>committed=i
    }
    TestCase {
        name: "Picker"
        when: windowShown
        function init() {
            choice.currentIndex=0
            choice.committed=-1
            choice.forceActiveFocus()
        }
        function test_click_and_cancel() {
            mouseClick(choice)
            tryCompare(choice.popup,"opened",true)
            const list=choice.popup.contentItem
            tryVerify(()=>!!list.itemAtIndex(2))
            mouseClick(list.itemAtIndex(2))
            tryCompare(choice.popup,"visible",false)
            compare(choice.committed,2)
            mouseClick(choice)
            keyClick(Qt.Key_Up)
            keyClick(Qt.Key_Escape)
            tryCompare(choice.popup,"visible",false)
            compare(choice.currentIndex,2)
        }
        function test_keyboard() {
            keyClick(Qt.Key_Space)
            tryCompare(choice.popup,"opened",true)
            keyClick(Qt.Key_Down)
            keyClick(Qt.Key_Return)
            tryCompare(choice,"committed",1)
        }
    }
}
