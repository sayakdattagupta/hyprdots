import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.common
import qs.drop

// a box in the middle of the focused screen. Escape or a click beside it closes it
PanelWindow {
    id: root
    property bool open: false
    property real boxWidth: 512
    default property alias content: box.content
    property bool closeOutside: true
    property var help: []              // its shortcuts, see KeyHelp
    property bool helped: false        // they are always there
    signal dismissed()

    function show() {
        const name = Hyprland.focusedMonitor?.name
        screen = Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0]
        Drops.bar = ""
        open = true
        box.shown = true
    }
    function hide() { if (open) { open = false; box.shown = false; dismissed() } }
    function hideNow() { if (open) { open = false; box.hideNow(); dismissed() } }

    visible: open || !box.gone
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
    Panel {
        id: box
        shown: false
        from: 1
        anchors.horizontalCenter: parent.horizontalCenter
        // the top edge stays where it is while a list gets shorter
        y: Math.round(Math.max(40, parent.height * 0.24))
        width: root.boxWidth
        height: inner.childrenRect.height + 2 * inset + (help.visible ? help.height + 12 : 0)
    }
    Item { x: box.x + box.inset; y: box.y + box.height - box.inset - help.height; width: box.width - 2 * box.inset; opacity: box.opacity
           KeyHelp { id: help; strip: true; fixed: root.helped; keys: root.help; open: root.visible } }
}
