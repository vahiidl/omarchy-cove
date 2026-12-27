import QtQuick
import QtTest
import "../ui"
import "../ui/NoticeModel.js" as Notices
import "../ui/NoticeTargets.js" as Targets
Item {
    width: 380; height: 570
    NotificationCenter {
        id: panel
        anchors.fill: parent
        live: "[]"; history: "[]"; quiet: false; hidden: []; ink: "white"
        resolveIcon: () => ""
        onRestore: ids => hidden=hidden.filter(id=>!ids.includes(id))
        onDismiss: ids => hidden = hidden.concat(ids)
        property var opened: []
        onOpenCard: target=>opened=opened.concat([target])
    }
    TestCase {
        name: "Notifications"
        when: windowShown
        function init() {
            panel.protectedView=false
            panel.live="[]"; panel.history="[]"; panel.hidden=[]; panel.policies={}
            panel.expanded=[]; panel.opened=[]; panel.showBody=true
        }
        function test_click_selected_card() {
            const rows=[{ts:panel.now-2,key:"new",app:"Cove",summary:"Some apps may show missing text",body:"Open Cove Settings"},
                        {ts:panel.now-4,key:"old",app:"Cove",summary:"Details",body:"https://example.org/older"}]
            panel.history=JSON.stringify(rows)
            const ids=panel.groups[0].rows.map(r=>r.id)
            wait(30)
            mouseClick(findChild(panel,"notice-"+ids[0]))
            wait(30)
            compare(panel.expanded.length,1)
            compare(panel.opened.length,0)
            mouseClick(findChild(panel,"notice-"+ids[0]))
            compare(panel.opened[0].kind,"checks")
            compare(panel.opened.length,1)
            const older=findChild(panel,"notice-"+ids[1])
            mouseClick(older)
            compare(panel.opened[1].url,"https://example.org/older")
            compare(panel.expanded.length,1)
            older.forceActiveFocus()
            keyClick(Qt.Key_Return)
            compare(panel.opened[2].id,ids[1])
            mouseClick(findChild(panel,"collapseGroup"))
            wait(30)
            compare(panel.expanded.length,0)
            mouseClick(findChild(panel,"dismiss-"+ids[0]))
            compare(panel.opened.length,3)
            compare(panel.hidden[0],ids[0])
            compare(panel.expanded.length,0)
            wait(30)
            mouseClick(findChild(panel,"notice-"+ids[1]))
            compare(panel.opened[3].url,"https://example.org/older")
            panel.undoClear()
        }
        function test_folded_status_without_link() {
            panel.history=JSON.stringify([1,2,3].map(i=>({ts:panel.now-i,key:String(i),
                app:"omarchy-action",summary:"Workspace layout set to tiling"})))
            const first=panel.groups[0].rows[0].id
            wait(30)
            const stack=findChild(panel,"notice-"+first)
            mouseClick(stack,stack.width/2,stack.height-3)
            compare(panel.expanded.length,1)
            compare(panel.opened.length,0)
            wait(30)
            panel.unavailableId=first
            mouseClick(findChild(panel,"collapseGroup"))
            compare(panel.unavailableId,"")
            wait(30)
            findChild(panel,"notice-"+first).forceActiveFocus()
            keyClick(Qt.Key_Return)
            compare(panel.expanded.length,1)
            compare(panel.opened.length,0)
        }
        function test_safe_destinations() {
            const row={key:"notice",app:"Mail",ts:panel.now,body:'<a href="https://example.org/a?x=3&amp;y=4">Open</a>'}
            compare(Targets.destination(row).url,"https://example.org/a?x=3&y=4")
            compare(Targets.destination({execArgv:'["bash","-c","ignored"]',link:"https://other.invalid"}).kind,"sender")
            compare(Targets.destination({body:"file:///etc/hosts"}).kind,"sender")
            compare(Targets.destination({app:"omasnap",execArgv:'["xdg-open","/tmp/example/screenshot-42.png"]'}).kind,"screenshot")
            compare(Targets.destination({app:"omasnap",execArgv:'["xdg-open","/tmp/../screenshot-42.png"]'}).kind,"sender")
            const win={appId:"org.example.mail"}
            compare(Targets.senderWindow({icon:"org.example.mail"},[{wayland:win}]),win)
            compare(Targets.senderWindow({app:"Mail"},[{wayland:win}]),null)
            panel.history=JSON.stringify([row])
            const card=panel.groups[0].rows[0]
            panel.policies={Mail:"private"}
            panel.activate(card)
            panel.policies={}
            panel.history="[]"
            panel.activate(card)
            compare(panel.opened.length,0)
        }
        function test_crash_history() {
            const crash={ts:panel.now,key:"a",app:"omarchy-action",summary:"Process crashed: node",urgency:2,
                         execArgv:JSON.stringify(["omarchy-agent-crash","452","node"])}
            const text=JSON.stringify([crash])
            compare(Notices.archiveTargets(text)[0].title,crash.summary)
            compare(Notices.archiveTargets(JSON.stringify([crash,{summary:crash.summary+" diagnostic"}])).length,0)
            compare(Notices.archiveTargets(text.replace("452","452; echo")).length,0)
            compare(Notices.archiveTargets(text.replace("omarchy-agent-crash","omarchy-agent")).length,0)
            compare(Notices.collect(text,text,[],panel.now,{})[0].rows.length,1)
            compare(Notices.collect("",text,[],panel.now,{})[0].rows[0].pid,"452")
            compare(Notices.collect("",text,[],panel.now,{"omarchy-action":"private"})[0].rows[0].pid,"")
            compare(Notices.collect("",text,[],panel.now,{"omarchy-action":"hidden"}).length,0)
        }
        function test_groups() {
            const rows = [{ts:panel.now-50,key:"1",app:"Mail",summary:"One",body:"Body"},
                          {ts:panel.now-10,key:"2",app:"Mail",summary:"Two",body:"<i>text</i>"},
                          {ts:panel.now-86401,key:"3",app:"Old"}]
            panel.history = JSON.stringify(rows)
            panel.live = JSON.stringify([rows[1]])
            wait(40)
            compare(panel.groups.length,1)
            compare(panel.groups[0].rows.length,2)
            compare(panel.groups[0].rows[0].title,"Two")
            verify(panel.actionable)
            panel.protectedView=true
            verify(!panel.actionable)
            compare(panel.groups.length,0)
            panel.protectedView=false
            panel.policies={Mail:"private"}
            verify(!panel.actionable)
            compare(panel.groups[0].rows[0].body,"")
            compare(panel.groups[0].rows[0].title,"Mail")
            panel.policies={Mail:"hidden"}
            compare(panel.groups.length,0)
            panel.policies={}
            panel.flip("Mail")
            wait(30)
            compare(panel.expanded.length,1)
            panel.clearRows([panel.groups[0].rows[0].id])
            compare(panel.groups[0].rows.length,1)
            verify(!panel.actionable)
            panel.undoClear()
            compare(panel.groups[0].rows.length,2)
            panel.live="[]"
            panel.history = "["
            compare(panel.groups.length,0)
        }
    }
}
