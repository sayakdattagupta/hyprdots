import QtQuick
import qs.common

// text that lights up under the pointer. filled: looks like a button
Item {
    id: root
    property string text
    property color ink: Theme.fg
    property color color: filled ? Theme.alpha(Theme.overlay, 0.45) : "transparent"
    property bool filled: false
    property bool stretch: false   // text on the left, as wide as the row
    readonly property bool hovered: area.containsMouse
    signal clicked()
    readonly property real want: label.implicitWidth + (filled ? 24 : 12)
    implicitWidth: Math.min(want, stretch ? 100000 : Room.of(root)); implicitHeight: 28
    opacity: enabled ? 1 : 0.4
    Rectangle {
        anchors { fill: parent; leftMargin: root.stretch && !root.filled ? -8 : 0; rightMargin: anchors.leftMargin }
        radius: Theme.radiusSmall
        color: root.color
        Rectangle { anchors.fill: parent; radius: parent.radius; color: Theme.hover; opacity: area.containsMouse && root.enabled ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.fade } } }
    }
    Label {
        id: label
        anchors { left: root.stretch ? parent.left : undefined; right: root.stretch ? parent.right : undefined
                  leftMargin: root.filled ? 8 : 0; rightMargin: root.filled ? 8 : 0; horizontalCenter: root.stretch ? undefined : parent.horizontalCenter }
        width: root.stretch ? undefined : Math.min(implicitWidth, root.width); height: parent.height; text: root.text; color: root.ink; elide: Text.ElideRight
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
