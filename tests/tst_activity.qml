import QtQuick
import QtTest
import "../ui"

Item {
    width: 344; height: 490
    Activity {
        id: shelf
        anchors.fill: parent
        ink: "white"; accent: "#147ffa"; rows: []; entries: []; protectedView: false
        onChanged: items=>entries=items
    }
    TestCase {
        name: "ActivityShelf"
        when: windowShown
        function init() { shelf.entries=[]; shelf.protectedView=false }
        function test_file_drop() {
            shelf.add(["https://example.org","file://host/a","file:///tmp/bad%","file:///tmp/A%20B.png","file:///tmp/A%20B.png"],true)
            compare(shelf.entries.length,1)
            compare(shelf.entries[0].title,"A B.png")
            compare(shelf.entries[0].value,"file:///tmp/A%20B.png")
        }
        function test_bound_and_privacy() {
            shelf.add(["   ","x".repeat(8193)],false)
            compare(shelf.entries.length,0)
            for (let i=0;i<12;i++) shelf.add(["Clip "+i],false)
            compare(shelf.entries.length,10)
            compare(shelf.entries[9].value,"Clip 2")
            shelf.add(["Clip 4"],false)
            compare(shelf.entries[0].value,"Clip 4")
            compare(shelf.entries.length,10)
            shelf.protectedView=true
            shelf.add(["Private"],false)
            compare(shelf.entries[0].value,"Clip 4")
        }
    }
}
