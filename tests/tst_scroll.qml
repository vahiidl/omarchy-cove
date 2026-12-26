import QtQuick
import QtTest
import "../ui"

Item {
    width: 400; height: 300
    GridView {
        id: grid
        width: 384; height: 256
        model: 20
        cellWidth: 128; cellHeight: 128
        boundsBehavior: Flickable.StopAtBounds
        snapMode: GridView.SnapToRow
        highlightMoveDuration: 0
        RowScroll { id: scroll; view: grid; step: 128; duration: 35 }
        delegate: Item { width: 128; height: 128 }
    }
    TestCase {
        name: "RowScroll"
        when: windowShown
        function test_scroll() {
            tryCompare(grid,"contentHeight",7*128)
            mouseWheel(grid,140,110,0,-120)
            tryCompare(grid,"contentY",128)
            mouseWheel(grid,140,110,0,-480)
            tryCompare(grid,"contentY",640)
            mouseWheel(grid,140,110,0,-120)
            wait(65)
            compare(grid.contentY,640)
            mouseWheel(grid,140,110,0,120)
            tryCompare(grid,"contentY",512)
            grid.contentY=385
            scroll.settle()
            tryCompare(grid,"contentY",384)
            grid.model=1
            tryCompare(grid,"contentY",0)
        }
    }
}
