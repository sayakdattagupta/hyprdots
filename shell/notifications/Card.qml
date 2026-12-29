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

    Timer { interval: root.note.seconds * 1000; running: interval > 0 && !hover.hovered; onTriggered: Notices.drop(root.note, true) }
    HoverHandler { id: hover }
    MouseArea {
        anchors { fill: parent; margins: -root.inset }
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) return Notices.closeAll()
            if (mouse.button === Qt.MiddleButton) root.note.notification?.actions.find(a => a.identifier === "default")?.invoke()
            if (mouse.button === Qt.LeftButton && root.note.file) Run.script("open", root.note.file)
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
            visible: text !== ""
            width: parent.width
            text: root.note.body
            textFormat: Text.StyledText   // bold, italic and links, nothing that loads files
            linkColor: Theme.accent2
            color: root.low ? Theme.fgDim : Theme.fg
            wrapMode: Text.Wrap; maximumLineCount: 6; elide: Text.ElideRight
            onLinkActivated: link => { if (/^https?:/.test(link)) Run.command(["xdg-open", link], "") }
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
                model: root.actions
                Rectangle {
                    required property var modelData
                    width: label.implicitWidth + 16; height: 26
                    radius: Theme.radiusSmall
                    color: area.containsMouse ? Theme.hover : Theme.alpha(Theme.overlay, 0.45)
                    Label { id: label; anchors.centerIn: parent; text: modelData.text }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: { modelData.invoke(); Notices.drop(root.note, true) } }
                }
            }
        }
    }
}
