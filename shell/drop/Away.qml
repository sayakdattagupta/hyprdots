import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.notifications

// while the bar or a notification has the keyboard: a click anywhere else gives it back
Variants {
    model: Drops.bar || Notices.steered ? Quickshell.screens : []
    PanelWindow {
        required property var modelData
        screen: modelData
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: 0
        WlrLayershell.namespace: "hyprdots-away"
        WlrLayershell.layer: WlrLayer.Top
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: { Drops.bar = ""; Notices.steered = false } }
    }
}
