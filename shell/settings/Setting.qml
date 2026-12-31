import QtQuick
import qs.common

// one setting, as a card. Shown on its own page, and wherever the search finds it
Item {
    id: root
    property string title
    property string about
    property string tip            // shown when the pointer rests on the title
    property string words          // more words the search should find
    property bool available: true
    default property alias controls: side.data
    property alias below: under.data
    property alias heading: over
    readonly property var page: { let p = parent; while (p && p.isPage === undefined) p = p.parent; return p }
    readonly property bool found: page ? page.matches(title + " " + about + " " + tip + " " + words) : true
    readonly property real pad: Theme.thin ? 14 : 0
    readonly property real room: width - 2 * pad
    visible: available && found
    width: parent?.width ?? 0
    height: body.height + 2 * (Theme.thin ? 11 : 4)

    Rectangle { anchors.fill: parent; visible: Theme.thin; color: Theme.card; radius: Theme.round ? Math.min(12, Theme.radius) : 0 }
    Column {
        id: body
        x: root.pad; anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 2 * root.pad
        spacing: 8
        Item {
            id: line
            readonly property bool tight: side.implicitWidth > 0 && width - side.implicitWidth - 20 < Math.max(150, Math.min(name.implicitWidth, width * 0.55))   // no room for the text: the controls go below it
            width: parent.width; height: tight ? text.implicitHeight + 8 + side.implicitHeight : Math.max(text.implicitHeight, side.implicitHeight, 28)
            Column {
                id: text
                y: line.tight ? 0 : Math.round((line.height - implicitHeight) / 2)
                width: line.tight ? parent.width : parent.width - side.implicitWidth - 20
                Label {
                    id: name
                    width: parent.width; text: root.title; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                    MouseArea { id: over; width: Math.min(parent.implicitWidth, parent.width); height: parent.height; acceptedButtons: Qt.NoButton; hoverEnabled: root.tip !== ""; onContainsMouseChanged: Settings.point(containsMouse ? over : null, root.tip) }
                }
                Label { width: parent.width; visible: root.about !== ""; text: root.about; color: Theme.fgDim; font.pixelSize: Theme.smallPx; wrapMode: Text.Wrap }
            }
            Row { id: side; readonly property bool isRow: true; anchors.right: parent.right; y: line.tight ? line.height - implicitHeight : Math.round((line.height - implicitHeight) / 2); spacing: 8 }
        }
        Column { id: under; width: parent.width; spacing: 8 }
    }
}
