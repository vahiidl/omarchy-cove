pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui" as CoveUi

// One row per contiguous run in the user's chosen order. Native plugins
// retain their own bar slots and cannot be loaded by an imported path.
Row {
    id: row
    property var host: null
    readonly property var bar: host?.bar || null
    readonly property int extent: host?.barSize || Style.bar.sizeHorizontal
    readonly property var service: bar?.shell?.serviceFor?.("vahid.cove") || null
    height: extent
    Repeater {
        model: row.host?.setting("statusItems",[]) || []
        Loader {
            id: slot
            required property var modelData
            sourceComponent: ({"omarchy.weather":weather,"omarchy.keyboard-layout":input,
                               "harshith.system-monitor":processor})[modelData.id] || null
            onLoaded: item.options=Qt.binding(()=>slot.modelData)
        }
    }

    component Button: WidgetButton {
        property var options: ({})
        bar: row.bar
        height: row.extent
        hasVisualContent: true
        fixedWidth: Style.bar.statusSlot
        Accessible.role: Accessible.Button
        Accessible.name: tooltipText
        Accessible.onPressAction: triggerPress(Qt.LeftButton)
    }
    Component {
        id: weather
        Item {
            id: weatherSlot
            property var options: ({})
            implicitWidth: Style.bar.statusSlot
            implicitHeight: row.extent
            Loader {
                id: forecast
                anchors.fill: parent
                active: !!row.bar
                source: "file:///usr/share/omarchy/shell/plugins/panels/weather/BarWidget.qml"
                onLoaded: {
                    item.settings=Qt.binding(()=>weatherSlot.options)
                    item.bar=Qt.binding(()=>row.bar)
                    item.inTraySection=Qt.binding(()=>row.host.inTraySection)
                }
            }
            Button {
                visible: !forecast.item?.visible
                tooltipText: qsTr("Weather")
                onPressed: forecast.item?.togglePanel()
                CoveUi.StatusGlyph {
                    anchors.centerIn: parent
                    symbol: "cloud"; ink: parent.foreground
                    height: Math.round(Style.bar.iconSize*4/3); width: Math.round(height*1.4)
                }
            }
        }
    }
    Component {
        id: processor
        Button {
            id: usage
            fixedWidth: Style.space(72)
            readonly property var samples: row.service?.dashboard
            readonly property int cpu: Math.round(100*(samples?.cpu?.slice(-1)[0] || 0))
            readonly property int ram: Math.round(100*(samples?.memory?.slice(-1)[0] || 0))
            property int overrideMode: 0
            readonly property string mode: overrideMode ? ["","CPU","Memory","Adaptive"][overrideMode] : options.barMode || "Adaptive"
            readonly property bool memory: mode==="Memory" || (mode==="Adaptive" && ram>cpu)
            readonly property int level: memory ? ram : cpu
            tooltipText: qsTr("CPU %1% · Memory %2%").arg(cpu).arg(ram)
            onPressed: button=>{
                if (button===Qt.MiddleButton) Quickshell.execDetached(["omarchy-launch-or-focus-tui","btop"])
                else if (button===Qt.RightButton) overrideMode=mode==="Adaptive" ? 1 : mode==="CPU" ? 2 : 3
                else row.host.openSection(19)
            }
            CoveUi.Ink {
                anchors.centerIn: parent
                scale: usage.pressScale
                color: usage.level>=Number(usage.options.criticalPercent || 95) ? "#ff655c" : usage.foreground
                font.pixelSize: Style.space(12)
                font.weight: Font.DemiBold
                font.features: ({"tnum":1})
                text: !usage.samples?.memory?.length ? "CPU —" : (usage.memory ? "RAM " : "CPU ")+usage.level+"%"
            }
        }
    }
    Component {
        id: input
        Button {
            id: keyboard
            fixedWidth: Style.space(34)
            tooltipText: layout.item?.layoutFull || qsTr("Input Sources")
            property bool showing: false
            property bool loaded: false
            onShowingChanged: if (showing) loaded=true
            function close() { showing=false }
            onPressed: button=>{
                if (button===Qt.LeftButton) showing=!showing
                else if (layout.item?.multipleInputs) Commons.InputMethodState.cycle()
                else layout.item?.cycleLayout()
            }
            Loader {
                id: layout
                visible: false
                active: !!row.bar
                source: "file:///usr/share/omarchy/shell/plugins/bar/widgets/KeyboardLayout.qml"
                onLoaded: { item.settings=Qt.binding(()=>keyboard.options); item.bar=Qt.binding(()=>row.bar) }
            }
            Rectangle {
                anchors.centerIn: parent
                width: Style.space(23); height: Style.space(16)
                radius: Style.space(4)
                scale: keyboard.pressScale
                readonly property bool plain: !!row.host?.studio.plainInput
                color: plain ? "transparent" : Qt.alpha(keyboard.foreground,keyboard.showing ? .34 : .18)
                border.width: plain ? 0 : 1; border.color: Qt.alpha(keyboard.foreground,.52)
                CoveUi.Ink {
                    anchors.centerIn: parent
                    font.pixelSize: Style.space(parent.plain ? 12 : 10); font.weight: Font.Bold
                    color: keyboard.foreground
                    text: layout.item?.inputLabel?.toUpperCase() || layout.item?.layoutFull?.slice(0,2).toUpperCase() || "⌨"
                }
            }
            Loader {
                active: keyboard.loaded
                sourceComponent: PanelHost {
                    anchorItem: keyboard; owner: keyboard; bar: row.bar; open: keyboard.showing
                    onDismissed: if (!keyboard.showing) keyboard.loaded=false
                    blurSource: row.host.barBlur()
                    studio: row.host.studio
                    contentWidth: menu.viewer ? 508 : 265
                    contentHeight: menu.implicitHeight
                    padding: 7
                    page: KeyboardMenu {
                        id: menu
                        keyboard: layout.item
                        onDismiss: keyboard.close()
                        onSettings: { keyboard.close(); row.host.openSection(9) }
                    }
                }
            }
        }
    }
}
