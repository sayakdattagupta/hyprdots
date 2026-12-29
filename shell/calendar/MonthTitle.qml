import QtQuick
import qs.common

// "December 2026", a click opens the choice of months
Item {
    id: root
    property string text
    property bool open: false
    property real size: Theme.fontPx + 2
    signal clicked()
    implicitWidth: label.implicitWidth + 16; implicitHeight: 30
    Rectangle { anchors.fill: parent; color: Theme.hover; visible: area.containsMouse || root.open }
    Label { id: label; x: 8; height: parent.height; text: root.text; color: Theme.accent; font { bold: true; pixelSize: root.size } }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
