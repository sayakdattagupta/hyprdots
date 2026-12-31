import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs.common
import qs.notifications
import qs.settings

// notifications that were not put away yet
Column {
    id: root
    width: 460
    spacing: 8
    Component.onCompleted: { Notices.unread = 0; now = Date.now() }
    Component.onDestruction: Notices.unread = 0
    property real now: Date.now()
    function ago(time) {
        const m = Math.floor((now - time) / 60000)
        return m < 1 ? "now" : m < 60 ? m + " min" : m < 1440 ? Math.floor(m / 60) + " h" : Qt.formatDateTime(new Date(time), "ddd d MMM")
    }
    function typed(event: var, at: var): bool {      // Delete puts away the one you are at
        if (event.key !== Qt.Key_Delete && event.key !== Qt.Key_Backspace) return false
        for (let p = at; p && p !== root; p = p.parent) if (p.modelData?.key !== undefined) { Notices.away(p.modelData.key); return true }
        return false
    }
    Head { text: "Do not disturb"; hasSwitch: true; on: Notices.still; onToggled: on => Notices.setStill(on) }
    Repeater {
        model: Notices.fresh.slice(0, 30)
        Rectangle {
            id: note
            required property var modelData
            readonly property string picture: modelData.icon ? (modelData.icon[0] === "/" ? "file://" + modelData.icon : Quickshell.iconPath(modelData.icon, true)) : ""
            width: root.width; height: words.implicitHeight + 18
            color: Theme.card
            border { width: modelData.urgency === NotificationUrgency.Critical ? 1 : 0; color: Theme.urgent }
            MouseArea { anchors.fill: parent; enabled: !!note.modelData.file; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: { Run.script("open", note.modelData.file); Drops.close() } }
            IconImage { id: icon; visible: note.picture !== ""; x: 10; y: 10; implicitSize: 28; source: note.picture }
            Column {
                id: words
                x: icon.visible ? 50 : 12; y: 9; width: parent.width - x - 40
                Item {
                    width: parent.width; height: 24
                    Label { width: parent.width - time.width - 8; height: parent.height; text: note.modelData.title; elide: Text.ElideRight }
                    Label { id: time; anchors.right: parent.right; height: parent.height; text: root.ago(note.modelData.time); color: Theme.muted; font.pixelSize: Theme.smallPx }
                }
                Label { visible: text !== ""; width: parent.width; text: note.modelData.body; textFormat: Text.StyledText; color: Theme.fgDim; font.pixelSize: Theme.smallPx; wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight }
                Row {
                    visible: !!note.modelData.file
                    topPadding: 4; spacing: 8
                    Button { filled: true; text: "Open"; onClicked: { Run.script("open", note.modelData.file); Drops.close() } }
                    Button { filled: true; text: "Folder"; onClicked: { Run.script("open", note.modelData.file.replace(/\/[^\/]*$/, "")); Drops.close() } }
                }
            }
            Button { anchors { right: parent.right; rightMargin: 6 } y: 7; width: 26; text: Theme.ic.close || "x"; ink: Theme.fgDim; onClicked: Notices.away(note.modelData.key) }
        }
    }
    Label { visible: Notices.fresh.length === 0; height: 34; text: "No notifications"; color: Theme.fgDim }
    Button { visible: Notices.fresh.length > 0; width: parent.width; stretch: true; ink: Theme.fgDim; text: "Clear all"; onClicked: Notices.clear() }
    Button { visible: Notices.history.length > 0; width: parent.width; stretch: true; ink: Theme.fgDim; text: "Notification history"; onClicked: { Drops.close(); Settings.show("Notifications") } }
}
