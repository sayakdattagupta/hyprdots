import QtQuick
import qs.common

// one line of a list: symbol, name, note on the right, and "···" that opens what is below it
Column {
    id: root
    property string glyph
    property string text
    property string note
    property bool chosen: false
    property color ink: chosen ? Theme.accent : Theme.fg   // of the symbol
    property bool more: false
    property bool open: false
    default property alias below: extra.data
    signal clicked()
    signal opened()
    width: parent?.width ?? 0

    Rectangle {
        width: parent.width; height: 30; radius: Theme.radiusSmall
        color: line.containsMouse || dots.containsMouse ? Theme.hover : "transparent"
        readonly property color ink: root.chosen ? Theme.accent : Theme.fg
        MouseArea { id: line; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
        Label { id: symbol; x: 4; width: 22; height: parent.height; text: root.glyph; color: root.ink }
        Label {
            anchors { left: symbol.right; leftMargin: 6; right: note.left; rightMargin: 8 }
            height: parent.height; text: root.text; color: parent.ink; elide: Text.ElideRight
        }
        Label { id: note; anchors { right: menu.left; rightMargin: 4 } height: parent.height; text: root.note; color: Theme.fgDim }
        Item {
            id: menu
            anchors.right: parent.right
            width: root.more ? 34 : 0; height: parent.height; visible: root.more
            Label { anchors.centerIn: parent; text: "···"; color: dots.containsMouse ? Theme.fg : Theme.fgDim }
            MouseArea { id: dots; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.opened() }
        }
    }
    Column { id: extra; x: 32; width: parent.width - 32; visible: root.open; topPadding: 4; bottomPadding: 6; spacing: 4 }
}
