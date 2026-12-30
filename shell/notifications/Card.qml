import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs.common

Panel {
    id: root
    required property var modelData
    readonly property var note: modelData
    readonly property bool critical: note.urgency === NotificationUrgency.Critical
    readonly property bool low: note.urgency === NotificationUrgency.Low
    readonly property string picture: note.image || (note.icon ? (note.icon[0] === "/" ? "file://" + note.icon : Quickshell.iconPath(note.icon, true)) : "")
    readonly property var actions: (note.notification?.actions ?? []).filter(a => a.identifier !== "default")

    width: parent?.width ?? 0
    pad: 14
    height: Math.max(text.implicitHeight, icon.visible ? icon.height : 0) + 2 * inset
    line: critical ? Theme.urgent : low && !Theme.thin ? Theme.overlay : Theme.lineColor
    from: Theme.barBottom ? 1 : -1
    shown: false
    Component.onCompleted: shown = true

    // waits while it is being read: the pointer has to move on it. One that just happens to be in this corner does not hold it
    property bool read: false
    property int hot: -1               // the button under the pointer
    Timer { interval: (root.read ? 2 : root.note.seconds) * 1000; running: root.note.seconds > 0 && !(root.read && over.containsMouse); onTriggered: Notices.drop(root.note, true) }
    // one area above everything, or text and buttons keep the pointer to themselves and it looks as if it had left
    MouseArea {
        id: over
        z: 10
        anchors { fill: parent; margins: -root.inset }
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        hoverEnabled: true
        property point first: Qt.point(-1, -1)
        function find(x: real, y: real): int { for (let i = 0; i < buttons.count; i++) { const b = buttons.itemAt(i), p = mapToItem(b, x, y); if (p.x >= 0 && p.y >= 0 && p.x < b.width && p.y < b.height) return i } return -1 }
        onContainsMouseChanged: { first = Qt.point(-1, -1); if (!containsMouse) root.hot = -1 }
        onPositionChanged: mouse => {
            root.hot = find(mouse.x, mouse.y)
            if (first.x < 0) first = Qt.point(mouse.x, mouse.y)
            else if (Math.abs(mouse.x - first.x) + Math.abs(mouse.y - first.y) > 6) root.read = true
        }
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) return Notices.closeAll()
            if (mouse.button === Qt.MiddleButton) root.note.notification?.actions.find(a => a.identifier === "default")?.invoke()
            else {
                const button = find(mouse.x, mouse.y), at = mapToItem(body, mouse.x, mouse.y), link = body.visible ? body.linkAt(at.x, at.y) : ""
                if (button >= 0) root.actions[button].invoke()
                else if (/^https?:/.test(link)) Run.command(["xdg-open", link], "")
                else if (root.note.file) Run.script("open", root.note.file)
            }
            Notices.drop(root.note, true)
        }
    }
    IconImage {
        id: icon
        visible: root.picture !== ""
        anchors.verticalCenter: parent.verticalCenter
        implicitSize: 44
        source: root.picture
    }
    Column {
        id: text
        x: icon.visible ? 58 : 0
        width: parent.width - x
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Label {
            width: parent.width
            text: root.note.title + (root.note.count > 1 ? "  (" + root.note.count + ")" : "")
            color: root.low ? Theme.fgDim : Theme.fg
            font.bold: true; elide: Text.ElideRight
        }
        Label {
            id: body
            visible: text !== ""
            width: parent.width
            text: root.note.body
            textFormat: Text.StyledText   // bold, italic and links, nothing that loads files
            linkColor: Theme.accent2
            color: root.low ? Theme.fgDim : Theme.fg
            wrapMode: Text.Wrap; maximumLineCount: 6; elide: Text.ElideRight
        }
        Rectangle {
            visible: root.note.value >= 0
            width: parent.width; height: 6; radius: Theme.round ? 3 : 0; color: Theme.overlay
            Rectangle { height: parent.height; radius: parent.radius; width: parent.width * Math.min(100, Math.max(0, root.note.value)) / 100; color: Theme.accent }
        }
        Row {
            visible: root.actions.length > 0
            topPadding: 6; spacing: 8
            Repeater {
                id: buttons
                model: root.actions
                Rectangle {
                    required property var modelData
                    required property int index
                    width: label.implicitWidth + 16; height: 26
                    radius: Theme.radiusSmall
                    color: index === root.hot ? Theme.hover : Theme.alpha(Theme.overlay, 0.45)
                    Label { id: label; anchors.centerIn: parent; text: modelData.text }
                }
            }
        }
    }
}
