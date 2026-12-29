import QtQuick
import qs.common

// a few options next to each other, the chosen one is filled. options: [{ value, text }]
Rectangle {
    id: root
    property var options: []
    property var value
    signal chosen(var value)
    implicitWidth: row.implicitWidth; implicitHeight: 28
    color: Theme.alpha(Theme.overlay, 0.45); radius: Theme.radiusSmall
    opacity: enabled ? 1 : 0.4
    Row {
        id: row
        Repeater {
            model: root.options
            Rectangle {
                required property var modelData
                readonly property bool on: modelData.value === root.value
                width: label.implicitWidth + 20; height: 28; radius: Theme.radiusSmall
                color: on ? Theme.accent : area.containsMouse ? Theme.hover : "transparent"
                Label { id: label; anchors.centerIn: parent; text: modelData.text; color: parent.on ? Theme.onAccent : Theme.fg }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (!parent.on) root.chosen(modelData.value) }
            }
        }
    }
}
