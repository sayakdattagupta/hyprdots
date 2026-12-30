import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.drop as Below   // by name: both folders have a Hidden and a Wifi

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData
    color: "transparent"
    WlrLayershell.namespace: "hyprdots-bar"   // hypr/keys.lua looks for this name to see if the shell is there
    anchors { left: true; right: true; top: !Theme.barBottom; bottom: Theme.barBottom }
    implicitHeight: Theme.barMargin + Theme.barHeight + Theme.barBorder
    readonly property real side: Theme.barStyle === "full" ? 0 : Theme.gap

    Rectangle {
        visible: Theme.barStyle !== "islands"
        x: bar.side; width: parent.width - 2 * bar.side
        y: Theme.barBottom ? 0 : Theme.barMargin; height: Theme.barHeight + Theme.barBorder
        radius: Theme.barStyle === "floating" ? Math.min(Theme.radius, height / 2) : 0
        color: Theme.bar
        border { width: Theme.barStyle === "floating" && Theme.thin ? 1 : 0; color: Theme.alpha(Theme.overlay, 0.55) }
        Rectangle {
            width: parent.width; height: Theme.barBorder
            y: Theme.barBottom ? 0 : parent.height - height
            color: Theme.overlay
        }
    }
    readonly property bool steered: Below.Drops.bar !== "" && Below.Drops.bar === screen?.name
    WlrLayershell.keyboardFocus: steered ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    onSteeredChanged: if (steered) steer.pick(steer.at?.visible ? steer.at : steer.first(), true); else steer.on = false
    Steer {
        id: steer
        main: right; out: 0
        onClosed: Below.Drops.bar = ""
        onPressed: Below.Drops.bar = ""
        onAfter: event => event.accepted = true
        x: bar.side; width: parent.width - 2 * bar.side
        y: Theme.barBottom ? Theme.barBorder : Theme.barMargin
        height: Theme.barHeight

        Island {
            id: left
            Workspaces { screenName: bar.screen?.name ?? "" }
            Hidden {}
            Title { room: clock.x - left.x - x - 40 }
        }
        Island { id: clock; anchors.horizontalCenter: parent.horizontalCenter; Clock {} }
        Island {   // left of the rest, and only there when something is in use
            visible: indicators.shown
            anchors { right: right.left; rightMargin: Theme.barStyle === "islands" ? 6 : 0 }
            Indicators { id: indicators }
        }
        Island {
            id: right
            anchors.right: parent.right
            Repeater {
                model: (Theme.t.bar_modules ?? "pulseaudio network bluetooth battery tray power").split(/\s+/).filter(m => m)
                Loader {
                    required property string modelData
                    readonly property var known: ({
                        pulseaudio: "Volume", network: "Wifi", bluetooth: "BluetoothState", battery: "Battery",
                        tray: "Tray", notifications: "Bell", power: "Power", cpu: "Cpu", memory: "Memory", filesystem: "Storage"
                    })
                    visible: item?.shown ?? false
                    source: known[modelData] ? known[modelData] + ".qml" : ""
                }
            }
        }
    }
}
