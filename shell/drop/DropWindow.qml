import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common

// the window below the bar that holds the open dropdown. The rest of the screen, not the bar, closes it
PanelWindow {
    id: root
    readonly property string name: Drops.name
    property string last: ""
    onNameChanged: if (name) last = name
    screen: Drops.screen ?? Quickshell.screens[0]
    visible: name !== "" || box.opacity > 0
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.namespace: "hyprdots-drop"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: name ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: Drops.close() }
    Rectangle {
        id: box
        readonly property real pad: 16 + Theme.border
        width: (content.item?.width ?? 300) + 2 * pad
        height: Math.min(parent.height - 12, (content.item?.implicitHeight ?? 0) + 2 * pad)
        x: Math.round(Math.max(6, Math.min(parent.width - width - 6, Drops.at - width / 2)))
        y: Theme.barBottom ? parent.height - height - 6 : 6
        color: Theme.bg
        border { width: Theme.border; color: Theme.accent }
        radius: Theme.radius
        opacity: root.name ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.fade } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        Flickable {
            anchors { fill: parent; margins: box.pad }
            contentHeight: content.height
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height + 1
            clip: interactive
            Loader {
                id: content
                focus: true
                active: root.visible
                source: ({ sound: "Sound.qml", wifi: "Wifi.qml", bluetooth: "Buds.qml", quick: "Quick.qml" })[root.last] ?? ""
                onLoaded: item.forceActiveFocus()
                Keys.onEscapePressed: Drops.close()
            }
        }
    }
}
