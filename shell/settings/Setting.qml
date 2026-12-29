import QtQuick
import qs.common

// one setting. Shown on its own page, and on every page's list when the search finds it
Column {
    id: root
    property string title
    property string about
    property string words          // more words the search should find
    property bool available: true
    default property alias controls: side.data
    property alias below: under.data
    readonly property var page: { let p = parent; while (p && p.isPage === undefined) p = p.parent; return p }
    readonly property bool found: page ? page.matches(title + " " + about + " " + words) : true
    visible: available && found
    width: parent?.width ?? 0
    spacing: 6

    Item {
        width: parent.width; height: Math.max(text.implicitHeight, side.implicitHeight, 32)
        Column {
            id: text
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - side.implicitWidth - 20
            Label { width: parent.width; text: root.title; elide: Text.ElideRight }
            Label { width: parent.width; visible: root.about !== ""; text: root.about; color: Theme.fgDim; font.pixelSize: Theme.fontPx - 3; wrapMode: Text.Wrap }
        }
        Row { id: side; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 10 }
    }
    Column { id: under; width: parent.width; spacing: 6 }
    Item { width: 1; height: 6 }
}
