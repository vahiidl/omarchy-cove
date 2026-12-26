import QtQuick
import QtTest
import "../ui"
Item {
    width: 380; height: 570
    NotificationCenter {
        id: panel
        anchors.fill: parent
        live: "[]"; history: "[]"; quiet: false; hidden: []; ink: "white"
        resolveIcon: () => ""
        onRestore: ids => hidden=hidden.filter(id=>!ids.includes(id))
        onDismiss: ids => hidden = hidden.concat(ids)
    }
    TestCase {
        name: "Notifications"
        when: windowShown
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
