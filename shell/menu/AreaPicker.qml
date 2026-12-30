import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.common

// an area of the screen, chosen with the keyboard: arrows move it, with shift they change its size, with ctrl in single steps
PanelWindow {
    id: root
    property bool open: false
    property rect area: Qt.rect(0, 0, 0, 0)
    property var origin: ({ x: 0, y: 0 })
    property var waiting: null
    signal chosen(string where)        // "x,y wxh"
    function present(): void {
        const m = Hyprland.focusedMonitor
        screen = Quickshell.screens.find(s => s.name === m?.name) ?? Quickshell.screens[0]
        origin = { x: m?.x ?? 0, y: m?.y ?? 0 }
        if (!area.width || area.x + area.width > screen.width || area.y + area.height > screen.height) area = Qt.rect(Math.round(screen.width / 4), Math.round(screen.height / 4), Math.round(screen.width / 2), Math.round(screen.height / 2))
        open = true; keys.forceActiveFocus()
    }
    onBackingWindowVisibleChanged: if (!backingWindowVisible && waiting) { const where = waiting; waiting = null; Qt.callLater(() => chosen(where)) }
    visible: open
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "hyprdots-area"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    Item {
        id: keys
        anchors.fill: parent; focus: true
        Keys.onPressed: event => {
            if (Hints.key(event)) return
            const by = event.modifiers & Qt.ControlModifier ? 1 : 20, a = root.area
            const [dx, dy] = { [Qt.Key_Left]: [-by, 0], [Qt.Key_Right]: [by, 0], [Qt.Key_Up]: [0, -by], [Qt.Key_Down]: [0, by] }[event.key] ?? [0, 0]
            if (event.key === Qt.Key_Escape) root.open = false
            else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) && !event.isAutoRepeat) { root.waiting = (root.origin.x + a.x) + "," + (root.origin.y + a.y) + " " + a.width + "x" + a.height; root.open = false }
            else if (dx || dy) {
                if (event.modifiers & Qt.ShiftModifier) root.area = Qt.rect(a.x, a.y, Math.max(20, Math.min(width - a.x, a.width + dx)), Math.max(20, Math.min(height - a.y, a.height + dy)))
                else root.area = Qt.rect(Math.max(0, Math.min(width - a.width, a.x + dx)), Math.max(0, Math.min(height - a.height, a.y + dy)), a.width, a.height)
            }
            else return
            event.accepted = true
        }
        Repeater {   // dark around it, but not so much that Hyprland blurs it
            model: [Qt.rect(0, 0, keys.width, root.area.y), Qt.rect(0, root.area.y + root.area.height, keys.width, keys.height - root.area.y - root.area.height),
                    Qt.rect(0, root.area.y, root.area.x, root.area.height), Qt.rect(root.area.x + root.area.width, root.area.y, keys.width - root.area.x - root.area.width, root.area.height)]
            Rectangle { required property rect modelData; x: modelData.x; y: modelData.y; width: modelData.width; height: modelData.height; color: Qt.rgba(0, 0, 0, 0.4) }
        }
        Rectangle { x: root.area.x - 2; y: root.area.y - 2; width: root.area.width + 4; height: root.area.height + 4; color: "transparent"; border { width: 2; color: Theme.accent } }
        Rectangle {
            x: root.area.x; y: root.area.y > 34 ? root.area.y - 34 : root.area.y + 6; width: size.implicitWidth + 16; height: 26; color: Theme.bg; border { width: 1; color: Theme.overlay }
            Label { id: size; x: 8; height: parent.height; text: root.area.width + " x " + root.area.height }
        }
        KeyHelp { x: 24; y: parent.height - height - 24; keys: [[["←", "→", "↑", "↓"], "Move"], [["Shift", "→"], "Change size"], [["Ctrl", "→"], "Single steps"], [["Enter"], "Take it"]] }
        MouseArea { anchors.fill: parent; onClicked: root.open = false }
    }
}
