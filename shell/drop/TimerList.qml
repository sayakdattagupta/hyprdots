import QtQuick
import qs.common

// the timers that are running
Column {
    id: root
    width: 380
    Head { text: "Timers" }
    Repeater {
        model: Countdown.list.map(t => t.id)      // so nothing is made anew every second
        Item {
            id: line
            required property var modelData
            readonly property var t: Countdown.list.find(t => t.id === modelData) ?? null
            width: root.width; height: 36
            Label { width: parent.width - side.width - 10; height: parent.height; elide: Text.ElideRight; text: line.t?.name || "Until " + Qt.formatTime(new Date(line.t?.end ?? 0), "HH:mm") }
            Row {
                id: side
                anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8
                Label { height: 28; text: line.t ? Countdown.left(line.t) : ""; color: Theme.accent }
                Button { filled: true; text: "+1 min"; onClicked: Countdown.more(line.modelData, 60000) }
                Button { filled: true; text: "Stop"; onClicked: Countdown.stop(line.modelData) }
            }
        }
    }
    Status { text: Countdown.list.length ? "" : "No timers" }
}
