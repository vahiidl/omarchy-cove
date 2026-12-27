import QtQuick
import QtTest
import "../ui"
import "../ui/MenuModel.js" as Menu

Item {
    width: 485; height: 480
    Preferences { id: preferences; live: true; compactStatus: true; menuWidgets: ["w:omarchy.weather:1"]; trayItems: [{id:"Orca"},{id:"Steam"}] }
    MenuEditor { id: editor; width: parent.width; prefs: preferences }
    TestCase {
        name: "MenuIcons"
        when: windowShown
        function test_sections() {
            const apps=[{id:"Steam"},{id:"Orca"},{id:"Other"},{id:"New"}]
            const config={collapseTray:true,menuOrder:["t:Steam","t:Orca","t:Other","c:controls","c:clock"],
                          menuModes:{"t:Orca":"pinned","t:Other":"hidden","c:clock":"drawer"}}
            const head=Menu.entries(config,["c:clock"],true,apps,true,"drawer")
            const nested=Menu.entries(config,["t:Steam"],false,apps,true,"drawer")
            const pinned=Menu.entries(config,["t:Orca","c:controls"],true,apps,true,"pinned")
            compare(head.map(r=>r.key),["t:New","c:clock"])
            compare(nested.map(r=>r.key),["t:Steam"])
            compare(pinned.map(r=>r.key),["t:Orca","c:controls"])
            compare(Menu.entries(config,["t:Steam"],false,[],true,"drawer").length,0)
        }
        function test_mixed() {
            const apps=preferences.trayItems
            compare(Menu.title("t:Orca_status_icon_1"),"Orca")
            compare(Menu.title("t:steam"),"Steam")
            const initial=editor.keys
            compare(initial[0],"w:omarchy.weather:1")
            compare(initial[1],"t:Orca")
            const hide=findChild(editor,"t:Orca-hidden")
            verify(hide)
            mouseClick(hide)
            compare(editor.mode("t:Orca"),"hidden")
            mouseClick(findChild(editor,"t:Orca-pinned"))
            compare(editor.mode("t:Orca"),"pinned")
            editor.choose("t:Steam","drawer")
            editor.choose("c:settings","hidden")
            verify(!preferences.settingsIcon)
            editor.choose("c:settings","pinned")
            verify(preferences.settingsIcon)
            const filter=findChild(editor,"iconSearch")
            filter.text="missing app"
            compare(editor.matches.length,0)
            filter.text="ORCA"
            compare(editor.matches,["t:Orca"])
            wait(24)
            mouseClick(findChild(editor,"t:Orca-move"))
            const menu=findChild(editor,"moveMenu")
            tryVerify(()=>menu.visible)
            mouseClick(menu.itemAt(3))
            tryVerify(()=>!menu.visible)
            filter.clear()
            compare(editor.keys[initial.length-1],"t:Orca")
            preferences.trayItems=[]
            verify(editor.keys.includes("t:Steam"))
            preferences.trayItems=apps.slice().reverse()
            const rows=Menu.entries(preferences.studio,null,true,preferences.trayItems,true)
            compare(rows[rows.length-1].item.id,"Orca")
            compare(rows.filter(r=>r.state==="drawer").map(r=>r.key),["t:Steam"])
            const earlier=Menu.entries(preferences.studio,["t:Steam"],false,apps,true)
            compare(earlier.length,0)
            const second=Menu.entries(preferences.studio,["c:controls"],true,apps.concat([{id:"New"}]),true)
            verify(second.some(r=>r.key==="t:New"))
            verify(!second.some(r=>r.key==="t:Orca"))
        }
    }
}
