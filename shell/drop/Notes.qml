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
    readonly property int most: 10     // of each app
    function ago(time) {
        const m = Math.floor((now - time) / 60000)
        return m < 1 ? "now" : m < 60 ? m + " min" : m < 1440 ? Math.floor(m / 60) + " h" : Qt.formatDateTime(new Date(time), "ddd d MMM")
    }
    function typed(event: var, at: var): bool {      // Delete puts away the one you are at, or the whole app
        if (event.key !== Qt.Key_Delete && event.key !== Qt.Key_Backspace) return false
        for (let p = at; p && p !== root; p = p.parent) {
            if (p.wholeApp !== undefined) { Notices.awayAll(p.wholeApp); return true }
            if (p.modelData?.key !== undefined) { Notices.away(p.modelData.key); return true }
        }
        return false
    }
    Head { text: "Do not disturb"; hasSwitch: true; on: Notices.still; onToggled: on => Notices.setStill(on) }
    Repeater {
        model: ScriptModel { values: Notices.groups.map(g => g.app) }
        Column {
            id: group
            required property string modelData
            readonly property string app: modelData
            readonly property var g: Notices.groups.find(g => g.app === app) ?? ({ name: "", list: [] })
            readonly property bool folded: Notices.folded.includes(app)
            width: root.width; spacing: 8; topPadding: 4
            Item {      // a click collapses the app, "Clear" puts all of its notifications away
                width: parent.width; height: 28
                Rectangle { anchors.fill: parent; color: Theme.hover; visible: fold.containsMouse }
                Label { id: name; width: Math.min(implicitWidth, 200); height: parent.height; elide: Text.ElideRight; text: (group.folded ? "▸ " : "▾ ") + group.g.name; color: Theme.accent }
                Label { id: count; anchors { left: name.right; leftMargin: 8 } height: parent.height; text: group.g.list.length; color: Theme.fgDim }
                Label { visible: group.folded; anchors { left: count.right; leftMargin: 12; right: clear.left; rightMargin: 8 } height: parent.height; elide: Text.ElideRight; text: group.g.list[0]?.title ?? ""; color: Theme.muted; font.pixelSize: Theme.smallPx }
                MouseArea { id: fold; property string wholeApp: group.app; anchors { fill: parent; rightMargin: clear.width + 4 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Notices.fold(group.app) }
                Button { id: clear; property string wholeApp: group.app; anchors.right: parent.right; text: "Clear"; ink: Theme.fgDim; onClicked: Notices.awayAll(group.app) }
            }
            Repeater {
                model: group.folded ? [] : group.g.list.slice(0, root.most)
                Rectangle {
                    id: note
                    required property var modelData
                    readonly property bool copies: Notices.hasCopy(modelData)
                    property bool done: false
                    function copy(): void { Notices.copyAgain(modelData); done = true; back.restart() }
                    Timer { id: back; interval: 1500; onTriggered: note.done = false }
                    readonly property string picture: modelData.icon ? (modelData.icon[0] === "/" ? "file://" + modelData.icon : Quickshell.iconPath(modelData.icon, true)) : ""
                    width: root.width; height: words.implicitHeight + 18
                    color: Theme.card
                    border { width: modelData.urgency === NotificationUrgency.Critical ? 1 : 0; color: Theme.urgent }
                    MouseArea { anchors.fill: parent; enabled: !!note.modelData.file || note.copies || Notices.canOpen(note.modelData); cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                            if (note.copies) return note.copy()
                            const e = note.modelData, all = Notices      // closing takes this away
                            Drops.close()
                            if (e.file) Run.script("open", e.file); else if (all.open(e)) all.away(e.key)
                        } }
                    IconImage { id: icon; visible: note.picture !== ""; x: 10; y: 10; implicitSize: 28; source: note.picture }
                    Column {
                        id: words
                        x: icon.visible ? 50 : 12; y: 9; width: parent.width - x - 40
                        Item {
                            width: parent.width; height: 24
                            Label { width: parent.width - time.width - 8; height: parent.height; text: note.modelData.title; elide: Text.ElideRight }
                            Label { id: time; anchors.right: parent.right; height: parent.height; text: root.ago(note.modelData.time); color: Theme.muted; font.pixelSize: Theme.smallPx }
                        }
                        Label { visible: text !== ""; width: parent.width; text: note.modelData.body.trim().replace(/\n/g, "<br>"); textFormat: Text.StyledText; color: Theme.fgDim; font.pixelSize: Theme.smallPx; wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight }
                        Row {
                            visible: !!note.modelData.file || note.copies
                            topPadding: 4; spacing: 8
                            Button { visible: note.copies; filled: true; text: note.done ? "Copied" : "Copy"; onClicked: note.copy() }
                            Button { visible: !!note.modelData.file; filled: true; text: "Open"; onClicked: { Run.script("open", note.modelData.file); Drops.close() } }
                            Button { visible: !!note.modelData.file; filled: true; text: "Folder"; onClicked: { Run.script("open", note.modelData.file.replace(/\/[^\/]*$/, "")); Drops.close() } }
                        }
                    }
                    Button { anchors { right: parent.right; rightMargin: 6 } y: 7; width: 26; text: Theme.ic.close || "x"; ink: Theme.fgDim; onClicked: Notices.away(note.modelData.key) }
                }
            }
            Button { visible: !group.folded && group.g.list.length > root.most; width: parent.width; stretch: true; ink: Theme.fgDim; text: (group.g.list.length - root.most) + " more"; onClicked: { Drops.close(); Settings.show("Notifications") } }
        }
    }
    Label { visible: Notices.fresh.length === 0; height: 34; text: "No notifications"; color: Theme.fgDim }
    Button { visible: Notices.fresh.length > 0; width: parent.width; stretch: true; ink: Theme.fgDim; text: "Clear all"; onClicked: Notices.clear() }
    Button { visible: Notices.history.length > 0; width: parent.width; stretch: true; ink: Theme.fgDim; text: "Notification history"; onClicked: { Drops.close(); Settings.show("Notifications") } }
}
