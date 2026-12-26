import QtQuick
import QtTest
import "../ui"
import "../ui/DockModel.js" as DockModel
import "../ui/AppIcon.js" as Icons
import "../ui/SwitchModel.js" as SwitchModel

Item {
    width: 900
    height: 300
    SwitchView { id: view; available: 460; apps: []; current: -1 }
    CalendarCard { id: card; width: 380; height: 273; ink: "black" }
    TestCase {
        name: "Switcher"
        when: windowShown
        function test_calendar() {
            card.month = new Date(2026,11,1)
            card.step(1)
            compare(card.month.getFullYear(),2027)
            compare(card.month.getMonth(),0)
            card.step(-1)
            compare(card.month.getMonth(),11)
        }
        function test_identify() {
            const pins=["omarchy-browser","omarchy-terminal"]
            const defaults={"omarchy-browser":"firefox","omarchy-terminal":"kitty"}
            compare(DockModel.appKey("firefox",defaults,pins),"omarchy-browser")
            compare(DockModel.appKey("firefox",defaults,pins.concat("firefox")),"firefox")
            compare(DockModel.appKey("zen",defaults,pins),"zen")
            compare(DockModel.appKey("foot",defaults,pins),"foot")
            compare(DockModel.appKey("kitty",defaults,pins),"omarchy-terminal")
            compare(DockModel.appKey("kitty",{},pins),"kitty")
            compare(Icons.lookup({"logo.png":"legacy"},"/first/logo.png","test"),"legacy")
            compare(Icons.lookup({version:2,apps:{test:"first"},icons:{}},"/first/logo.png","test"),"first")
            compare(Icons.resolve("/path #1/x.png"),"file:///path%20%231/x.png")
        }
        function test_dock() {
            compare(DockModel.mode("always",1,true),"reserve")
            compare(DockModel.mode("always",2,true),"off")
            compare(DockModel.mode("hidden",0,false),"auto")
            compare(DockModel.mode("always",0,false),"reserve")
            compare(DockModel.action([],1).action,"launch")
            compare(DockModel.action([{active:true,address:"a"}],1).action,"minimize")
            compare(DockModel.action([{minimized:true,address:"a",origin:1}],1).action,"restore")
            compare(DockModel.action([{active:false,address:"a",workspace:1}],1).action,"focus")
        }
        function test_indicatorSpacing() {
            for (const slot of [19,28,44,55,68]) {
                const size=Math.max(16,slot-10)
                const inset=DockModel.indicatorInset(slot+12,size,3)
                const fromRim=inset-2-1
                const fromIcon=(slot+12-size*240/256)/2+3-inset-2
                verify(fromRim>=2 && fromIcon>=2)
                verify(Math.abs(fromRim-fromIcon)<=1)
            }
        }
        function test_dockGeometry() {
            const items=[{id:"apps"},{id:"files"},{id:"browser"},{id:"terminal"}]
            const wrapped={id:"browser"}
            compare(DockModel.iconIndex(items,wrapped.id),2)
            compare(DockModel.iconIndex(items.slice(1),wrapped.id),1)
            compare(DockModel.iconIndex(items,"closed"),-1)
            compare(DockModel.slotAt(10+2.5*55,55,4),2)
            compare(DockModel.slotAt(-4,55,4),0)
            compare(DockModel.slotAt(249,55,4),3)
            const reserve=[0,26,0,73]
            compare(DockModel.overlayPoint("bottom",2560,1440,2560,167,reserve,1307,126),{x:1307,y:1399})
            compare(DockModel.overlayPoint("bottom",2560,1440,2560,507,reserve,1307,466),{x:1307,y:1399})
            compare(DockModel.overlayPoint("left",1920,1080,210,1054,reserve,32,340),{x:32,y:366})
            compare(DockModel.overlayPoint("right",1920,1080,210,1054,reserve,178,340),{x:1888,y:366})
            compare(DockModel.wave(0),1)
            compare(DockModel.wave(2),0)
            compare(DockModel.push(-1),-DockModel.push(1))
        }
        DockGlass { width: 398; height: 67; dark: true; tint: 0.6 }
        Preferences { id: prefs }
        function test_indicator() {
            compare(prefs.border,2)
            prefs.border=3
            prefs.highlightWindow=false
            compare(prefs.border,0)
            prefs.highlightWindow=true
            compare(prefs.border,3)
            prefs.border=0
            verify(!prefs.highlightWindow)
        }
        function test_groups() {
            const windows = [
                {address:"a",id:"browser",rank:2},
                {address:"b",id:"editor",rank:0},
                {address:"c",id:"Browser",rank:1},
                {address:"d",id:"music",rank:3},
                {address:"e",id:"dialog",skip:true}
            ]
            let apps = SwitchModel.group(windows,"b",["b","d","c"])
            compare(apps.length,3)
            compare(apps[0].id,"editor")
            compare(apps[1].id,"music")
            compare(apps[2].windows[0].address,"c")
            compare(SwitchModel.advance(0,-1,3),2)
            compare(SwitchModel.advance(2,1,3),0)
            compare(SwitchModel.advance(0,1,0),-1)
            compare(SwitchModel.remember(["a","b"],"b"),["b","a"])
        }
        function test_many() {
            view.apps = Array.from({length:35}, (_, i) => ({name:"App "+i, icon:""}))
            view.current = 34
            verify(view.implicitWidth<=view.available)
            compare(view.start+view.count,35)
        }
    }
}
