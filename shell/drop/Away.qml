import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.common
import qs.notifications

// while the bar or a notification has the keyboard: a click anywhere else gives it back
Variants {
    model: Drops.bar || Notices.steered ? Quickshell.screens : []
    PanelWindow {
        id: away
        required property var modelData
        screen: modelData
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: 0
        WlrLayershell.namespace: "hyprdots-away"
        WlrLayershell.layer: WlrLayer.Top
        KeyHelp {
            x: 24; y: away.height - height - 24
            open: Drops.bar ? Drops.bar === away.screen?.name : Hyprland.focusedMonitor?.name === away.screen?.name
            keys: Drops.bar ? [[["Shift", "Enter"], "Right click"], [["M"], "Middle click"], [["↑", "↓"], "Scroll, volume"]] : [[["←", "→"], "Choose a button"], [["Delete"], "Remove"]]
        }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: { Drops.bar = ""; Notices.steered = false } }
    }
}
