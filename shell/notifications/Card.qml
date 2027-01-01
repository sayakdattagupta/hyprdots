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

    function act(button: int): bool {      // true: its app was opened, so it is dealt with
        if (button >= 0) actions[button].invoke()
        else if (Notices.hasCopy(note)) Notices.copyAgain(note)
        else if (note.file) Run.script("open", note.file)
        else return Notices.open(note)
        return false
    }
    // left and right choose a button, Enter presses it, Delete takes the notification away
    function steer(event: var): bool {
        const n = actions.length
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) { if (n) hot = Math.max(0, Math.min(n - 1, hot + (event.key === Qt.Key_Left ? -1 : 1))) }
        else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) Notices.drop(note, true)
        else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) {
            if (event.isAutoRepeat) return true
            const button = hot, all = Notices, it = note      // the app may take it back at once, and this card with it
            Notices.steered = false
            all.finish(it, act(button))
        }
        else return false
        return true
    }
    Connections { target: Notices; function onSteeredChanged() { root.hot = -1 } }
    // waits while it is being read: the pointer has to move on it. One that just happens to be in this corner does not hold it
    property bool read: false
    property int hot: -1               // the button under the pointer
    Timer { interval: (root.read ? 2 : root.note.seconds) * 1000; running: root.note.seconds > 0 && !Notices.steered && !(root.read && over.containsMouse); onTriggered: Notices.drop(root.note, true) }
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
            const all = Notices, it = root.note      // see above
            let opened = false
            if (mouse.button === Qt.MiddleButton) opened = Notices.open(root.note)
            else {
                const button = find(mouse.x, mouse.y), at = mapToItem(body, mouse.x, mouse.y), link = body.visible ? body.linkAt(at.x, at.y) : ""
                if (button < 0 && /^https?:/.test(link)) Run.command(["xdg-open", link], "")
                else opened = root.act(button)
            }
            all.finish(it, opened)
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
            visible: root.note.body !== ""
            width: parent.width
            text: root.note.body.trim().replace(/\n/g, "<br>")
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
        Flow {
            visible: root.actions.length > 0
            width: parent.width; topPadding: 6; spacing: 8
            Repeater {
                id: buttons
                model: root.actions
                Rectangle {
                    required property var modelData
                    required property int index
                    width: label.implicitWidth + 16; height: 28
                    radius: Theme.radiusSmall
                    color: index === root.hot ? Theme.hover : Theme.alpha(Theme.overlay, 0.45)
                    Label { id: label; anchors.centerIn: parent; text: modelData.text }
                }
            }
        }
    }
}
