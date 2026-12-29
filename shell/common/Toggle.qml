import QtQuick
import qs.common

Rectangle {
    id: root
    property bool on: false
    signal toggled(bool on)
    implicitWidth: 38; implicitHeight: 20
    radius: Theme.radius ? 10 : 0
    color: on ? Theme.accent : Theme.overlay
    opacity: enabled ? 1 : 0.4
    Behavior on color { ColorAnimation { duration: Theme.fade } }
    Rectangle {
        x: root.on ? parent.width - width - 3 : 3; y: 3
        width: 14; height: 14; radius: Theme.radius ? 7 : 0
        color: root.on ? Theme.onAccent : Theme.fgDim
        Behavior on x { NumberAnimation { duration: Theme.fade } }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggled(!root.on) }
}
