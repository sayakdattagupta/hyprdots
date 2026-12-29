import QtQuick
import qs.common

// one event: new, to change, or only to read when its calendar comes from an address
Column {
    id: root
    spacing: 8
    readonly property var e: Dates.draft ?? {}
    readonly property bool made: !!e.uid
    readonly property bool series: made && !!e.rid
    readonly property bool fixed: made && Dates.calendar(e.cal)?.kind === "web"

    property bool allDay: false
    property string first: ""
    property string last: ""
    property string start: ""
    property string end: ""
    property string repetition: "none"
    property string until: ""
    property var remind: null
    property string cal: ""
    property string scope: "one"
    property bool sure: false          // asked once before deleting
    property string wrong: ""

    Connections { target: Dates; function onDraftChanged() { root.take() } }
    Component.onCompleted: take()
    function take(): void {
        if (!Dates.draft) return
        allDay = e.allDay; first = e.first; last = e.last
        // an end at midnight belongs to the next day
        if (!allDay && made && e.end === "00:00" && e.start !== "00:00" && e.first === e.last) last = Dates.add(last, 1)
        start = allDay ? "09:00" : e.start; end = allDay ? "10:00" : e.end
        repetition = e.repeat; until = e.until; remind = e.alarms[0] ?? null; cal = e.cal; scope = "one"; sure = false; wrong = ""
        title.text = made && e.title === "(no title)" ? "" : e.title; place.text = e.place; notes.text = e.notes
        title.input.cursorPosition = 0   // a long title shows its beginning
        if (!made) Qt.callLater(() => title.grab())
    }

    // --- the start pushes the end along
    function minutes(t: string): int { const p = t.split(":").map(Number); return p[0] * 60 + p[1] }
    function moveFirst(k: string): void { last = Dates.add(last, Dates.apart(first, k)); first = k }
    function moveStart(t: string): void {
        const total = minutes(end) + minutes(t) - minutes(start), days = Math.floor(total / 1440)
        end = Dates.clockText(total - days * 1440); last = Dates.add(last, days); start = t
    }
    function readTime(text: string): string {   // 15:30, 1530, 15 or 3:30pm
        const m = text.trim().toLowerCase().match(/^(\d{1,2})[:.]?(\d{2})?\s*(am|pm)?$/)
        if (!m) return ""
        const h = m[3] ? Number(m[1]) % 12 + (m[3] === "pm" ? 12 : 0) : Number(m[1]), min = Number(m[2] ?? 0)
        return h < 24 && min < 60 ? Dates.clockText(h * 60 + min) : ""
    }
    function readDay(text: string): string {
        const m = text.trim().match(/^(\d{4})-(\d{1,2})-(\d{1,2})$/), d = m ? new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3])) : null
        return d && d.getMonth() === Number(m[2]) - 1 ? Dates.key(d) : ""
    }
    function save(): void {
        for (const f of [startDay, startTime, endDay, endTime, untilDay]) f.finish()
        if (wrong) return
        if (!title.text.trim()) { wrong = "It needs a title"; title.grab(); return }
        const want = { uid: e.uid, rid: e.rid, scope, title: title.text, allDay, first, last, start, end, repeat: repetition, until: repetition === "none" ? "" : until, place: place.text, notes: notes.text, remind }
        if (made) { want.cal = e.cal; if (cal !== e.cal && !(series && scope === "one")) want.to = cal } else want.cal = cal
        Dates.act(["save"], JSON.stringify(want), ok => { if (ok) { Dates.leave(); Dates.day = want.first } })
    }
    function remove(): void {
        if (!sure) { sure = true; return }
        Dates.act(["delete"], JSON.stringify({ cal: e.cal, uid: e.uid, rid: e.rid, scope: series ? scope : "all" }), ok => { if (ok) Dates.leave() })
    }

    component Entry: Field {   // a day or time that is checked when you leave it
        id: entry
        property string now
        property var read
        signal picked(string value)
        implicitHeight: 28
        text: now
        onNowChanged: text = now
        function finish(): void {
            if (text === now || !visible) return
            const v = read(text)
            if (v) { root.wrong = ""; picked(v); text = Qt.binding(() => now) } else root.wrong = "Write days like 2026-12-31 and times like 15:30"
        }
        input.onEditingFinished: finish()
    }
    component When: Item {
        id: line
        property string label
        property string day
        property bool timed: false
        default property alias rest: row.data
        signal stepped(int days)
        width: root.width; height: 28
        Label { height: 28; text: line.label; color: Theme.fgDim }
        Row {
            id: row
            anchors.right: parent.right
            Label { height: 28; rightPadding: 4; text: line.day ? Qt.formatDate(Dates.dated(line.day), "ddd") : ""; color: Theme.fgDim; font.pixelSize: Theme.smallPx }
            Button { width: 20; text: "‹"; onClicked: line.stepped(-1) }
            Button { width: 20; text: "›"; onClicked: line.stepped(1) }
        }
    }

    // --- only to read
    Column {
        visible: root.fixed; width: parent.width; spacing: 6
        Label { width: parent.width; text: root.e.title ?? ""; wrapMode: Text.Wrap; font { bold: true; pixelSize: Theme.fontPx + 2 } }
        Label { width: parent.width; wrapMode: Text.Wrap; text: root.fixed ? Dates.nice(root.e.first) + "\n" + Dates.when(root.e, root.e.first) : "" }
        Label { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; text: root.e.place ?? ""; color: Theme.fgDim }
        Label { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; text: root.e.notes ?? ""; color: Theme.fgDim; font.pixelSize: Theme.smallPx }
        Label { width: parent.width; wrapMode: Text.Wrap; text: "From “" + (Dates.calendar(root.e.cal)?.name ?? "") + "”. It comes from an address and can only be changed there."; color: Theme.muted; font.pixelSize: Theme.smallPx }
    }
    // --- to change
    Column {
        visible: !root.fixed; width: parent.width; spacing: 8
        Field { id: title; width: parent.width; hint: "Title"; onAccepted: root.save(); input.KeyNavigation.tab: root.allDay ? place.input : startTime.input }
        Item { width: parent.width; height: 28
               Label { height: 28; text: "Whole day"; color: Theme.fgDim }
               Toggle { anchors { right: parent.right; verticalCenter: parent.verticalCenter } on: root.allDay
                        onToggled: on => { root.allDay = on; root.remind = on ? null : 10; if (on && root.end === "00:00" && root.last > root.first) root.last = Dates.add(root.last, -1) } } }
        When {
            label: "Starts"; day: root.first; onStepped: n => root.moveFirst(Dates.add(root.first, n))
            Entry { id: startDay; width: 118; now: root.first; read: root.readDay; onPicked: v => root.moveFirst(v) }
            Item { visible: !root.allDay; width: 6; height: 1 }
            Entry { id: startTime; visible: !root.allDay; width: 68; now: root.start; read: root.readTime; onPicked: v => root.moveStart(v); input.KeyNavigation.tab: endTime.input }
        }
        When {
            label: "Ends"; day: root.last; onStepped: n => { if (Dates.add(root.last, n) >= root.first) root.last = Dates.add(root.last, n) }
            Entry { id: endDay; width: 118; now: root.last; read: root.readDay; onPicked: v => root.last = v }
            Item { visible: !root.allDay; width: 6; height: 1 }
            Entry { id: endTime; visible: !root.allDay; width: 68; now: root.end; read: root.readTime; onPicked: v => root.end = v; input.KeyNavigation.tab: place.input }
        }
        Pick {
            visible: !root.series || root.scope === "all"
            label: "Repeats"; value: root.repetition; onChosen: v => root.repetition = v
            options: [{ value: "none", text: "Never" }, { value: "daily", text: "Every day" }, { value: "weekdays", text: "Monday to Friday" }, { value: "weekly", text: "Every week" },
                      { value: "fortnightly", text: "Every 2 weeks" }, { value: "monthly", text: "Every month" }, { value: "yearly", text: "Every year" }].concat(root.e.repeat === "other" ? [{ value: "other", text: "Its own rule" }] : [])
        }
        Item {
            visible: !["none", "other"].includes(root.repetition) && (!root.series || root.scope === "all"); width: parent.width; height: 28
            Label { height: 28; text: "Until"; color: Theme.fgDim }
            Entry { id: untilDay; anchors.right: parent.right; width: 150; hint: "forever"; now: root.until; read: t => root.readDay(t); onPicked: v => root.until = v; onEdited: t => { if (!t) root.until = "" } }
        }
        Pick {
            label: "Reminder"; value: root.remind; onChosen: v => root.remind = v
            options: {
                const list = root.allDay ? [{ value: null, text: "None" }, { value: -540, text: "At 9:00 that day" }, { value: 900, text: "At 9:00 the day before" }]
                    : [{ value: null, text: "None" }, { value: 0, text: "At the start" }, { value: 5, text: "5 minutes before" }, { value: 10, text: "10 minutes before" }, { value: 30, text: "30 minutes before" }, { value: 60, text: "1 hour before" }, { value: 1440, text: "1 day before" }]
                return list.some(o => o.value === root.remind) ? list : list.concat([{ value: root.remind, text: root.remind + " minutes before" }])
            }
        }
        Pick {
            visible: !(root.series && root.scope === "one") && options.length > 1
            label: "Calendar"; value: root.cal; onChosen: v => root.cal = v
            options: Dates.calendars.filter(c => c.kind !== "web").map(c => ({ value: c.id, text: c.name }))
        }
        Field { id: place; width: parent.width; hint: "Place or link"; onAccepted: root.save(); input.KeyNavigation.tab: notes }
        Rectangle {
            width: parent.width; height: 84; color: Theme.alpha(Theme.overlay, 0.45); border { width: notes.activeFocus ? 1 : 0; color: Theme.accent }
            Flickable {
                id: page
                anchors { fill: parent; margins: 6 } contentHeight: notes.height; clip: true; boundsBehavior: Flickable.StopAtBounds
                TextEdit {
                    id: notes
                    width: page.width; height: Math.max(implicitHeight, page.height); wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; selectByMouse: true
                    color: Theme.fg; selectionColor: Theme.accent; selectedTextColor: Theme.onAccent; font { family: Theme.font; pixelSize: Theme.smallPx }
                    KeyNavigation.tab: title.input; KeyNavigation.priority: KeyNavigation.BeforeItem
                    onCursorRectangleChanged: { if (cursorRectangle.y < page.contentY) page.contentY = cursorRectangle.y; else if (cursorRectangle.y + cursorRectangle.height > page.contentY + page.height) page.contentY = cursorRectangle.y + cursorRectangle.height - page.height }
                    Label { visible: notes.text === ""; text: "Notes"; color: Theme.muted; font.pixelSize: Theme.smallPx }
                }
            }
        }
    }
    Button { visible: !!root.e.link; width: parent.width; filled: true; stretch: true; text: "Open " + (root.e.link ?? "").replace(/^https?:\/\/(www\.)?/, ""); onClicked: Run.command(["xdg-open", root.e.link], "") }
    Choices { visible: root.series && !root.fixed && !root.e.changed; options: [{ value: "one", text: "Only this one" }, { value: "all", text: "All of them" }]; value: root.scope; onChosen: v => { root.scope = v; root.sure = false } }
    Label { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; text: root.wrong || Dates.error; color: Theme.urgent; font.pixelSize: Theme.smallPx }
    Row {
        spacing: 8
        Button { visible: !root.fixed; filled: true; enabled: !Dates.busy; text: root.made ? "Save" : "Add"; color: Theme.accent; ink: Theme.onAccent; onClicked: root.save() }
        Button { filled: true; text: root.fixed ? "Close" : "Cancel"; onClicked: Dates.leave() }
        Button { visible: root.made && !root.fixed; filled: true; enabled: !Dates.busy; ink: Theme.urgent; text: !root.sure ? "Delete" : root.series && root.scope === "all" ? "Really, all?" : "Really?"; onClicked: root.remove() }
    }
}
