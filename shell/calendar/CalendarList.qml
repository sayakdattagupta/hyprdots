import QtQuick
import qs.common
import qs.drop

// which calendars there are: show or hide them, name, colour, remove
Column {
    id: root
    property string open: ""
    property bool sure: false
    onOpenChanged: sure = false
    function ago(t: real): string { const m = Math.floor(Date.now() / 60000 - t / 60); return m < 2 ? "just now" : m < 90 ? m + " min ago" : m < 2880 ? Math.round(m / 60) + " h ago" : Math.round(m / 1440) + " days ago" }

    Head { text: "Calendars" }
    Repeater {
        model: Dates.calendars
        Entry {
            id: entry
            required property var modelData
            glyph: modelData.shown ? "■" : "□"; ink: Dates.colour(modelData.id)
            text: modelData.name; note: modelData.failed ? "!" : ""
            more: true; open: root.open === modelData.id
            onClicked: Dates.act([modelData.shown ? "hide" : "show", modelData.id], "", null)
            onOpened: root.open = open ? "" : modelData.id
            Field { width: parent.width; implicitHeight: 28; text: entry.modelData.name; onAccepted: t => Dates.act(["name", entry.modelData.id, t], "", null) }
            Row {
                spacing: 4
                Repeater {
                    model: 6
                    Rectangle {
                        required property int index
                        width: 28; height: 22; color: (Theme.t.colours ?? [])[index] ?? Theme.muted
                        border { width: entry.modelData.colour === index + 1 ? 2 : 0; color: Theme.accent }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Dates.act(["colour", entry.modelData.id, String(parent.index + 1)], "", null) }
                    }
                }
            }
            Label { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; color: entry.modelData.failed ? Theme.urgent : Theme.fgDim; font.pixelSize: Theme.smallPx
                    text: entry.modelData.kind !== "web" ? "" : (entry.modelData.failed ? entry.modelData.failed + ". " : "") + "Updated " + root.ago(entry.modelData.updated ?? 0) }
            Row {
                spacing: 8
                Button { visible: entry.modelData.kind === "web"; filled: true; enabled: !Dates.busy; text: Dates.busy ? "…" : "Refresh"; onClicked: Dates.act(["refresh", "all"], "", null) }
                Button { filled: true; ink: root.sure ? Theme.urgent : Theme.fg; text: root.sure ? "Really?" : "Remove"
                         onClicked: { if (!root.sure) root.sure = true; else { root.open = ""; Dates.act(["remove", entry.modelData.id], "", null) } } }
            }
        }
    }
    Item {
        width: parent.width; height: 42
        Label { height: parent.height; text: "Week starts"; color: Theme.fgDim }
        Choices { anchors { right: parent.right; verticalCenter: parent.verticalCenter } options: [{ value: true, text: "Mon" }, { value: false, text: "Sun" }]; value: Dates.mondays; onChosen: v => Dates.act(["week", v ? "monday" : "sunday"], "", null) }
    }
}
