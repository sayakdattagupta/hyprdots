import QtQuick
import qs.common

// heading, with a switch on the right if it has one
Item {
    id: root
    property string text
    property bool hasSwitch: false
    property alias on: toggle.on
    signal toggled(bool on)
    width: parent?.width ?? 0; height: 28
    Label { text: root.text; color: Theme.fgDim; height: parent.height }
    Toggle { id: toggle; visible: root.hasSwitch; anchors { right: parent.right; verticalCenter: parent.verticalCenter } onToggled: on => root.toggled(on) }
}
