import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.common

// notifications in the corner next to the bar, on the screen in use
PanelWindow {
    id: root
    visible: Notices.popups.length > 0
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    color: "transparent"
    WlrLayershell.namespace: "hyprdots-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    anchors { right: true; top: !Theme.barBottom; bottom: Theme.barBottom }
    margins { right: Theme.gap + 6; top: Theme.gap + 6; bottom: Theme.gap + 6 }
    implicitWidth: 360
    implicitHeight: Math.max(1, column.implicitHeight)

    Column {
        id: column
        width: parent.width
        spacing: 6
        Repeater {
            model: ScriptModel { values: Notices.popups; objectProp: "key" }
            Card {}
        }
    }
}
