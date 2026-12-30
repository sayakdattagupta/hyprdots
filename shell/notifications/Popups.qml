import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.common
import qs.drop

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
    // room around the cards for their shadow
    readonly property real room: Theme.shadow ? 30 : 0
    // next to an open dropdown, not on top of it
    readonly property bool aside: Drops.name !== "" && Drops.screen === screen && Drops.right > (screen?.width ?? 0) - 370 - 2 * Theme.gap
    margins { right: (aside ? screen.width - Drops.left + Theme.gap : Theme.gap) - room; top: Theme.barBottom ? 0 : Theme.gap - room; bottom: Theme.barBottom ? Theme.gap - room : 0 }
    implicitWidth: 370 + 2 * room
    implicitHeight: Math.max(1, column.implicitHeight + 2 * room)
    mask: Region { item: column }

    // only after its shortcut, a notification never takes the keyboard by itself
    WlrLayershell.keyboardFocus: Notices.steered ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    Connections { target: Notices; function onSteeredChanged() { if (Notices.steered) steer.pick(steer.first(), true); else steer.on = false } }
    Steer {
        id: steer
        anchors.fill: parent
        onClosed: Notices.steered = false
        onAfter: event => event.accepted = true
        Column {
            id: column
            x: root.room; y: root.room
            width: 370
            spacing: 8
            Repeater {
                model: ScriptModel { values: Notices.popups; objectProp: "key" }
                Card {}
            }
        }
    }
}
