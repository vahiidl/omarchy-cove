import QtQuick
import QtTest
import "../ui"

Item {
    id: screen
    width: 1180
    height: 820
    Desktop { id: desk; anchors.fill: parent }
    TestCase {
        name: "Gallery"
        when: windowShown
        function capture(name, target) {
            wait(100)
            grabImage(target || desk).save(name + ".png")
        }
        function test_gallery() {
            const panel = findChild(desk, "settings")
            capture("overview")
            for (let i=0; i<6; i++) {
                desk.visit(i)
                capture(["appearance","dock","menu","wallpaper","mouse","trackpad"][i],panel)
            }
            desk.minimized = true
            capture("desktop")
            desk.preferences.appearance = 1
            capture("midnight")
            desk.preferences.appearance = 0
            desk.visit(0)
            wait(100)
            desk.spaces.add()
            desk.spaces.select(1)
            desk.spaces.setWallpaper(1)
            desk.spaces.select(0)
            desk.spaces.overview = true
            wait(240)
            capture("spaces")
            desk.spaces.overview = false
            desk.preferences.appearance = 1
            desk.preferences.iconStyle = 1
            capture("dark",panel)
            screen.width = 420
            screen.height = 520
            capture("compact")
        }
    }
}
