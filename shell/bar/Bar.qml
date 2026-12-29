import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData
    color: "transparent"
    WlrLayershell.namespace: "hyprdots-bar"   // hypr/keys.lua looks for this name to see if the shell is there
    anchors { left: true; right: true; top: !Theme.barBottom; bottom: Theme.barBottom }
    implicitHeight: Theme.barHeight + Theme.barBorder

    Rectangle {
        anchors.fill: parent
        color: Theme.alpha(Theme.bgAlt, Theme.barOpacity)
        Rectangle {
            width: parent.width; height: Theme.barBorder
            y: Theme.barBottom ? 0 : parent.height - height
            color: Theme.overlay
        }
    }
    Item {
        y: Theme.barBottom ? Theme.barBorder : 0
        width: parent.width; height: Theme.barHeight

        Row {
            id: left
            height: parent.height
            spacing: 9
            Workspaces { screenName: bar.screen?.name ?? "" }
            Title { room: clock.x - x - 24 }
        }
        Clock { id: clock; anchors.horizontalCenter: parent.horizontalCenter }
        Row {
            anchors.right: parent.right
            height: parent.height
            spacing: 18
            Repeater {
                model: (Theme.t.bar_modules ?? "pulseaudio network bluetooth battery tray power").split(/\s+/).filter(m => m)
                Loader {
                    required property string modelData
                    readonly property var known: ({
                        pulseaudio: "Volume", network: "Wifi", bluetooth: "BluetoothState", battery: "Battery",
                        tray: "Tray", power: "Power", cpu: "Cpu", memory: "Memory", filesystem: "Storage"
                    })
                    visible: item?.shown ?? false
                    source: known[modelData] ? known[modelData] + ".qml" : ""
                }
            }
        }
    }
}
