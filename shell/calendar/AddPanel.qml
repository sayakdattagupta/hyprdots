import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import qs.common

// events from a file, or a calendar that is read from an address and stays up to date
Column {
    id: root
    spacing: 8
    property string file: ""
    property var found: null           // what is in it
    property string into: "auto"
    property string said: ""

    Component.onCompleted: take()
    Connections { target: Dates; function onIncomingChanged() { root.take() } }
    function take(): void {
        const what = Dates.incoming
        if (!what) return
        Dates.incoming = ""
        if (/^(webcals?|https?):/i.test(what)) { root.drop(); address.text = what } else root.look(what)
    }
    function drop(): void { file = ""; found = null; into = "auto"; Dates.error = "" }
    function look(path: string): void {
        drop(); said = ""; file = path
        Run.job(["calendar", "look", path], "", (ok, text) => { if (ok) found = JSON.parse(text); else { Dates.error = text; file = "" } })
    }
    function days(c: var): string {
        const f = k => Qt.formatDate(Dates.dated(k), "MMM yyyy")
        return c.events + (c.events === 1 ? " event, " : " events, ") + (c.first === c.last ? Qt.formatDate(Dates.dated(c.first), "d MMM yyyy") : f(c.first) === f(c.last) ? f(c.first) : f(c.first) + " to " + f(c.last))
    }
    component Hint: Label { width: root.width; wrapMode: Text.Wrap; color: Theme.fgDim; font.pixelSize: Theme.smallPx }

    Label { height: 28; text: "Import a file"; color: Theme.accent; font.bold: true }
    Column {
        visible: root.found === null; width: parent.width; spacing: 6
        Hint { text: "An .ics file, or the .zip that Google Calendar exports. Drop it on this window, or choose one:" }
        Repeater {
            model: FolderListModel { folder: "file://" + Quickshell.env("HOME") + "/Downloads"; nameFilters: ["*.ics", "*.ical", "*.ical.zip", "*.ics.zip"]; showDirs: false; caseSensitive: false; sortField: FolderListModel.Time }
            Button { required property string fileName; required property string filePath; width: root.width; stretch: true; filled: true; text: fileName; onClicked: root.look(filePath) }
        }
        Field { id: path; width: parent.width; hint: "~/Downloads/calendar.ics"; onAccepted: t => { if (t.trim()) root.look(t.trim()) } }
    }
    Column {
        visible: root.found !== null; width: parent.width; spacing: 6
        Label { width: parent.width; text: root.found?.file ?? ""; elide: Text.ElideMiddle }
        Repeater {
            model: root.found?.calendars ?? []
            Rectangle {
                required property var modelData
                width: root.width; height: 48; color: Theme.card
                Label { x: 10; y: 4; width: parent.width - 20; height: 21; text: parent.modelData.name; elide: Text.ElideRight }
                Label { x: 10; y: 25; width: parent.width - 20; height: 18; text: root.days(parent.modelData) + (root.into !== "auto" ? "" : parent.modelData.into === "new" ? "" : "  → " + (Dates.calendar(parent.modelData.into)?.name ?? "")); color: Theme.fgDim; font.pixelSize: Theme.smallPx; elide: Text.ElideRight }
            }
        }
        Pick {
            label: "Put it in"; value: root.into; onChosen: v => root.into = v
            options: [{ value: "auto", text: (root.found?.calendars ?? []).some(c => c.into !== "new") ? "Where it fits" : "A new calendar" }].concat((root.found?.calendars ?? []).some(c => c.into !== "new") ? [{ value: "new", text: "A new calendar" }] : [])
                .concat(Dates.calendars.filter(c => c.kind !== "web").map(c => ({ value: c.id, text: c.name })))
        }
        Row {
            spacing: 8
            Button { filled: true; enabled: !Dates.busy; text: "Import"; color: Theme.accent; ink: Theme.onAccent
                     onClicked: { const day = root.found.calendars.length === 1 && root.found.calendars[0].events === 1 ? root.found.calendars[0].first : ""
                                  Dates.act(["import", root.file, root.into], "", (ok, text) => { if (ok) { root.drop(); root.said = text.trim(); if (day) Dates.day = day } }) } }
            Button { filled: true; text: "Cancel"; onClicked: root.drop() }
        }
    }
    Item { width: 1; height: 6 }
    Label { height: 28; text: "Follow an address"; color: Theme.accent; font.bold: true }
    Hint { text: "Stays up to date by itself and is only read. In Google Calendar: Settings, your calendar, “Secret address in iCal format”. In Outlook: Settings, Shared calendars, Publish, ICS." }
    Field { id: address; width: parent.width; hint: "https:// or webcal://"; onAccepted: follow.clicked() }
    Button { id: follow; filled: true; enabled: !Dates.busy; text: Dates.busy ? "…" : "Follow"
             onClicked: { if (!address.text.trim()) return; root.said = ""; Dates.act(["subscribe"], address.text.trim(), (ok, text) => { if (ok) { address.text = ""; root.said = text.trim() } }) } }
    Label { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; text: Dates.error || root.said; color: Dates.error ? Theme.urgent : Theme.fg; font.pixelSize: Theme.smallPx }
    Item { width: 1; height: 6 }
    Button { filled: true; text: "Done"; onClicked: Dates.leave() }
}
