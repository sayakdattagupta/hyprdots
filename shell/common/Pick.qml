import QtQuick
import qs.common

// a setting with its choices folded away. options: [{ value, text }]
Column {
    id: root
    property string label
    property var options: []
    property var value
    property bool open: false
    signal chosen(var value)
    width: parent?.width ?? 0
    onVisibleChanged: open = false
    Item {
        width: parent.width; height: 30
        Label { id: name; height: parent.height; text: root.label; color: Theme.fgDim }
        Button {
            anchors { right: parent.right; left: name.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
            filled: true; stretch: true; text: (root.open ? "▴ " : "▾ ") + (root.options.find(o => o.value === root.value)?.text ?? "")
            onClicked: root.open = !root.open
        }
    }
    Repeater {
        model: root.open ? root.options : []
        Button {
            required property var modelData
            readonly property bool on: modelData.value === root.value
            x: 12; width: root.width - 12; stretch: true; text: Theme.bullet(on) + modelData.text; ink: on ? Theme.accent : Theme.fg
            onClicked: { const list = root, v = modelData.value; list.open = false; list.chosen(v) }     // closing it removes this button, and with it the names above
        }
    }
}
