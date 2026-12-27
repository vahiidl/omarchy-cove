pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Io

// A standalone process survives the reload that installs or removes the bar.
ShellRoot {
    FloatingWindow {
        id: win
        title: "Cove Setup"
        implicitWidth: 680
        implicitHeight: 706
        minimumSize: Qt.size(420,490)
        color: night ? "#1c1e23" : "#f6f7fa"
        property bool night: true
        property var report: ({})
        property string problem: ""
        property string done: ""
        readonly property color ink: night ? "#f8f8fb" : "#171a22"
        readonly property color muted: night ? "#c0c5d0" : "#535867"
        readonly property bool activeDesktop: report.active===true
        readonly property bool canApply: report.ok===true && report.registered===true && !job.running && !problem
        onVisibleChanged: if (!visible && !job.running) Qt.quit()
        Connections { target: job; function onRunningChanged() { if (!job.running && !win.visible) Qt.quit() } }
        Process {
            id: job
            property string action
            function start(verb) {
                if (running) return
                win.problem=""
                action=verb
                const helper=decodeURIComponent(Qt.resolvedUrl("cove.py").toString().replace(/^(file|qs):\/\//,""))
                const choices={appearance:win.night?1:0,keepLayout:layoutBox.checked,keepWallpaper:wallBox.checked}
                command=["python3","-B",helper,verb,JSON.stringify(verb==="activate"?choices:{})]
                running=true
            }
            stdout: StdioCollector {
                onStreamFinished: {
                    try {
                        const reply=JSON.parse(text)
                        if (reply.error) win.problem=[reply.error,reply.hint].filter(Boolean).join(" ")
                        else if (job.action==="doctor") win.report=reply
                        else if (reply.restored) win.done=qsTr("Your previous desktop is back.")
                        else if (reply.active) win.done=qsTr("Cove is ready. Open System Settings from the menu bar.")
                        else win.problem=qsTr("Check the current desktop state and try again.")
                    } catch(e) { win.problem=qsTr("Cove could not read the desktop check. Run cove.py doctor in a terminal.") }
                }
            }
        }
        Component.onCompleted: job.start("doctor")
        component LabelText: Text {
            textFormat: Text.PlainText
            color: win.ink
            font.family: "Adwaita Sans"
            font.pixelSize: 14
            wrapMode: Text.Wrap
        }
        component Action: Button {
            id: action
            property bool primary: false
            implicitWidth: implicitContentWidth+32; implicitHeight: 36
            opacity: enabled ? 1 : .55
            background: Rectangle {
                radius: 11
                color: action.primary ? (action.down?"#0050ba":"#0769df") : Qt.alpha(win.ink,action.hovered?.16:.09)
                border.width: action.visualFocus?2:0
                border.color: win.ink
            }
            contentItem: LabelText {
                text: action.text; color: action.primary ? "white" : win.ink
                font.weight: Font.DemiBold
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            }
        }
        Flickable {
            anchors { fill: parent; margins: 24; bottomMargin: 76 }
            clip: true
            contentHeight: body.height
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            Column {
                id: body
                width: parent.width; spacing: 15
                Row {
                    width: parent.width; spacing: 13
                    Image { width: 52; height: width; source: "assets/cove.svg"; sourceSize.width: 104 }
                    Column {
                        width: parent.width-68
                        LabelText { text: win.activeDesktop ? qsTr("Return to Omarchy") : qsTr("Welcome to Cove"); font.pixelSize: 25; font.weight: Font.Bold }
                        LabelText { text: qsTr("Desktop preview  ·  0.23 beta"); color: win.muted }
                    }
                }
                Image {
                    width: parent.width
                    height: width*9/16
                    fillMode: Image.PreserveAspectFit
                    source: win.night ? "media/dark.jpg" : "media/light.jpg"
                    sourceSize.width: 1350
                    Rectangle { anchors.fill: parent; color: "transparent"; border.color: Qt.alpha(win.ink,.17) }
                }
                Row {
                    visible: !win.activeDesktop && !win.done
                    spacing: 8
                    Action { text: qsTr("Light"); primary: !win.night; enabled: !job.running; onClicked: win.night=false }
                    Action { text: qsTr("Dark"); primary: win.night; enabled: !job.running; onClicked: win.night=true }
                }
                LabelText {
                    width: parent.width
                    text: win.done || (win.activeDesktop ?
                        qsTr("Restore the saved bar, Dock, shortcuts, theme and workspace layout, then disable Cove. Your files stay in place.") :
                        qsTr("Apply a new bar, Dock, theme, Alt+Tab switcher and window styling. Your current desktop is backed up first. Super+Space keeps opening Omarchy."))
                }
                Flow {
                    width: parent.width; spacing: 10
                    visible: !win.activeDesktop && !win.done
                    CheckBox { id: layoutBox; checked: true; enabled: !job.running; text: qsTr("Keep workspace layout"); palette.windowText: win.ink }
                    CheckBox { id: wallBox; enabled: !job.running; text: qsTr("Keep wallpaper"); palette.windowText: win.ink }
                }
                LabelText {
                    width: parent.width
                    color: win.problem ? (win.night?"#ffafa7":"#9d240e") : win.muted
                    text: win.problem || (job.running ? qsTr("Checking desktop…") : win.done ? "" :
                        !win.report.registered ? qsTr("Enable the Cove bar widget first.") :
                        qsTr("Omarchy %1  ·  Desktop checks passed").arg(win.report.omarchy || ""))
                }
                LabelText {
                    visible: win.report.fontCache?.status==="conflict"
                    width: parent.width; color: win.muted
                    text: qsTr("A font cache conflict was found. Review the optional repair in Diagnostics.")
                }
            }
        }
        Row {
            anchors { right: parent.right; bottom: parent.bottom; margins: 22 }
            spacing: 10
            Action { text: win.done?qsTr("Done"):qsTr("Cancel"); enabled: !job.running; onClicked: Qt.quit() }
            Action {
                visible: !win.done
                primary: true
                enabled: !job.running && (!!win.problem || win.canApply)
                text: job.running ? qsTr("Working…") : win.problem ? qsTr("Check again") :
                    win.activeDesktop ? qsTr("Restore Omarchy") : qsTr("Apply Cove")
                onClicked: job.start(win.problem ? "doctor" : win.activeDesktop?"deactivate":"activate")
            }
        }
    }
}
