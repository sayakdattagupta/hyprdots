import QtQuick
import qs.common
import qs.menu

Rectangle {
    readonly property bool shown: true
    color: Theme.urgent
    implicitWidth: symbol.implicitWidth + 14
    implicitHeight: Theme.barHeight
    Label { id: symbol; anchors.centerIn: parent; text: Theme.ic.power ?? "⏻"; color: Theme.onAccent }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Menus.power() }
}
