import QtQuick
import qs.common

// a line inside a card: text on the left, what can be changed on the right
Item {
    property string text
    default property alias inside: side.data
    width: parent?.width ?? 0; height: 34
    Label { text: parent.text; height: parent.height; color: Theme.fgDim }
    Row { id: side; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8 }
}
