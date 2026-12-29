import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.common

// one line of a menu, see MenuWindow for what it can show. { head: "Files" } is a heading
Rectangle {
    id: row
    required property var modelData
    required property int index
    readonly property bool chosen: ListView.isCurrentItem
    readonly property color ink: chosen ? Theme.onAccent : Theme.fg
    signal chosenBy()      // the pointer moved onto it
    signal clicked()
    readonly property bool head: !!modelData.head
    height: head ? 28 : modelData.picture ? 76 : 38
    color: chosen ? Theme.accent : "transparent"
    radius: Theme.radiusSmall

    Label { visible: row.head; x: 12; height: parent.height; text: row.modelData.head ?? ""; color: Theme.muted; font.pixelSize: Theme.smallPx }
    IconImage {
        id: picture
        readonly property string file: row.modelData.icon ? Quickshell.iconPath(row.modelData.icon, true) || Quickshell.iconPath("application-x-executable", true) : ""
        visible: file !== ""
        x: 12; anchors.verticalCenter: parent.verticalCenter
        implicitSize: 22
        source: file
    }
    Image { id: photo; visible: !!row.modelData.picture; x: 12; anchors.verticalCenter: parent.verticalCenter; width: 104; height: 62; fillMode: Image.PreserveAspectFit; asynchronous: true; sourceSize: Qt.size(208, 124); source: visible ? "file://" + row.modelData.picture : "" }
    Label { id: glyph; visible: text !== ""; x: 12; height: parent.height
            text: row.modelData.glyph || (row.modelData.icon !== undefined && !picture.visible ? Theme.ic.window ?? "" : ""); color: row.ink }
    Label {
        readonly property real start: photo.visible ? 130 : row.modelData.icon !== undefined || glyph.visible ? 46 : 12
        x: start; height: parent.height
        width: parent.width - start - 12 - (side.text ? side.width + 12 : 0)
        text: row.modelData.text ?? ""; color: row.ink; elide: Text.ElideRight
    }
    Label { id: side; anchors { right: parent.right; rightMargin: 12 } width: Math.min(implicitWidth, row.width * 0.5); elide: Text.ElideMiddle; height: parent.height; text: row.modelData.side ?? ""; color: row.chosen ? Theme.onAccent : Theme.fgDim }
    MouseArea {
        anchors.fill: parent
        enabled: !row.head
        hoverEnabled: true
        // only a pointer that really moves chooses, not one that happens to rest where the list opens
        property point was: Qt.point(-1, -1)
        onPositionChanged: mouse => {
            const p = mapToGlobal(mouse.x, mouse.y)
            if (was.x >= 0 && (p.x !== was.x || p.y !== was.y)) row.chosenBy()
            was = p
        }
        onClicked: row.clicked()
    }
}
