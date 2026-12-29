import QtQuick
import qs.common

// text that lights up under the pointer. filled: looks like a button
Rectangle {
    id: root
    property string text
    property color ink: Theme.fg
    property bool filled: false
    property bool stretch: false   // text on the left, as wide as the row
    signal clicked()
    implicitWidth: label.implicitWidth + (filled ? 24 : 12); implicitHeight: 28
    radius: Theme.radiusSmall
    opacity: enabled ? 1 : 0.4
    color: area.containsMouse && enabled ? (filled ? Theme.overlay : Theme.surface) : filled ? Theme.surface : "transparent"
    Label {
        id: label
        anchors { left: root.stretch ? parent.left : undefined; leftMargin: 6; right: root.stretch ? parent.right : undefined; rightMargin: 6
                  horizontalCenter: root.stretch ? undefined : parent.horizontalCenter }
        height: parent.height; text: root.text; color: root.ink; elide: Text.ElideRight
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
