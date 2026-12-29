import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.common

// a box in the middle of the focused screen. Escape or a click beside it closes it
PanelWindow {
    id: root
    property bool open: false
    property real boxWidth: 512
    default property alias content: inner.data
    property bool closeOutside: true
    signal dismissed()

    function show() {
        const name = Hyprland.focusedMonitor?.name
        screen = Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0]
        open = true
    }
    function hide() { if (open) { open = false; dismissed() } }

    function hideNow() { fading.enabled = false; hide(); fading.enabled = true }

    visible: open || box.opacity > 0
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea {
        anchors.fill: parent
        enabled: root.open
        acceptedButtons: Qt.AllButtons
        onPressed: if (root.closeOutside) root.hide()
    }
    Rectangle {
        id: box
        anchors.centerIn: parent
        width: root.boxWidth
        height: inner.childrenRect.height + 2 * (18 + Theme.border)
        color: Theme.bg
        border { width: Theme.border; color: Theme.accent }
        radius: Theme.radius
        opacity: root.open ? 1 : 0
        Behavior on opacity { id: fading; NumberAnimation { duration: Theme.fade } }

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        Item {
            id: inner
            anchors { fill: parent; margins: 18 + Theme.border }
        }
    }
}
