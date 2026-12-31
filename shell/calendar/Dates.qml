pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.common
import qs.drop
import qs.notifications

// days and events for the dropdown and the window. bin/calendar does the work, a day is always "2026-12-31"
Singleton {
    id: root
    property bool open: false          // the window
    property string view: "month"      // or week
    property string page: "day"        // its left side: day, event or add
    property var draft: null           // the event that is open there
    property string incoming: ""       // a file or address to import
    property string error: ""
    property bool busy: false

    property string day: ""
    readonly property string month: day.slice(0, 7)
    property var calendars: []
    property bool mondays: true
    property var events: []
    property var index: ({})           // the events of each day

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property string today: key(clock.date)
    readonly property int minute: clock.date.getHours() * 60 + clock.date.getMinutes()

    // --- days
    function key(d: date): string { return Qt.formatDate(d, "yyyy-MM-dd") }
    function dated(k: string): date { const p = k.split("-").map(Number); return new Date(p[0], p[1] - 1, p[2]) }
    function add(k: string, days: int): string { const d = dated(k); return key(new Date(d.getFullYear(), d.getMonth(), d.getDate() + days)) }
    function apart(a: string, b: string): int { return Math.round((dated(b) - dated(a)) / 86400000) }
    function addMonths(k: string, n: int): string {   // 31 January and one month is 28 February
        const d = dated(k), last = new Date(d.getFullYear(), d.getMonth() + n + 1, 0).getDate()
        return key(new Date(d.getFullYear(), d.getMonth() + n, Math.min(d.getDate(), last)))
    }
    function weekOf(k: string): var { const back = (dated(k).getDay() - (mondays ? 1 : 0) + 7) % 7; return Array.from({ length: 7 }, (_, i) => add(k, i - back)) }
    function weeksOf(k: string, always: int): var {
        const first = weekOf(k.slice(0, 7) + "-01")[0], out = []
        for (let i = 0; i < 6; i++) if (i === 0 || i < always || add(first, 7 * i).slice(0, 7) === k.slice(0, 7)) out.push(Array.from({ length: 7 }, (_, d) => add(first, 7 * i + d)))
        return out
    }
    function weekNumber(k: string): int {
        const d = dated(k), thursday = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 4 - (d.getDay() || 7))
        return Math.floor(Math.round((thursday - new Date(thursday.getFullYear(), 0, 1)) / 86400000) / 7) + 1
    }
    function nice(k: string): string {
        const n = apart(today, k), text = Qt.formatDate(dated(k), dated(k).getFullYear() === dated(today).getFullYear() ? "dddd d MMMM" : "ddd d MMMM yyyy")
        return n === 0 ? "Today, " + text : n === 1 ? "Tomorrow, " + text : text
    }
    function clockText(minutes: int): string { return String(Math.floor(minutes / 60) % 24).padStart(2, "0") + ":" + String(minutes % 60).padStart(2, "0") }

    // --- events
    function of(k: string): var { return index[k] ?? [] }
    function calendar(id: string): var { return calendars.find(c => c.id === id) }
    function colour(id: string): color { return (Theme.t.colours ?? [])[(calendar(id)?.colour ?? 4) - 1] ?? Theme.accent2 }
    // a whole day or longer: a bar, not a line with a time
    function wide(e: var): bool { return e.allDay || e.first !== e.last && (apart(e.first, e.last) > 1 || e.to >= e.from) }
    function chosen(e: var): bool { return draft !== null && draft.uid !== "" && draft.uid === e.uid && draft.rid === e.rid }
    function when(e: var, k: string): string {
        if (e.allDay) return e.first === e.last ? "all day" : "until " + Qt.formatDate(dated(e.last), "d MMM")
        if (e.first !== k) return e.last !== k ? "all day" : "until " + Theme.time(e.end)
        return e.start === e.end && e.first === e.last ? Theme.time(e.start) : Theme.time(e.start) + "–" + Theme.time(e.end)
    }
    // puts events below each other in a row of days, so nothing overlaps: [{ e, from, to, lane }]
    function lanes(days: var, all: bool): var {
        const seen = new Set(), last = days[days.length - 1], out = [], used = []
        for (const k of days) for (const e of root.of(k)) if ((all || wide(e)) && (wide(e) || e.first >= days[0])) seen.add(e)
        const list = [...seen].map(e => ({ e, big: wide(e), from: Math.max(0, apart(days[0], e.first)), to: wide(e) ? Math.min(days.length - 1, apart(days[0], e.last)) : apart(days[0], e.first) }))
        list.sort((a, b) => b.big - a.big || (a.big ? a.from - b.from || b.to - a.to : 0) || a.e.sort.localeCompare(b.e.sort))
        for (const one of list) {
            let lane = 0
            while (used[lane]?.some(o => o.from <= one.to && o.to >= one.from)) lane++
            if (!used[lane]) used[lane] = []
            used[lane].push(one); one.lane = lane; out.push(one)
        }
        return out
    }

    property int asked: 0
    function load(): void {
        const number = ++asked, first = month + "-01"
        Run.job(["calendar", "events", add(first, -8), add(first, 45)], "", (ok, text) => {
            if (number !== asked) return   // another month was asked for since
            if (!ok) { error = text; return }
            const j = JSON.parse(text), map = {}
            for (const e of j.events) {
                const from = add(first, -8), to = add(first, 45)
                for (let k = e.first < from ? from : e.first; k <= e.last && k <= to; k = add(k, 1)) (map[k] = map[k] ?? []).push(e)
            }
            for (const k in map) map[k].sort((a, b) => wide(b) - wide(a) || a.sort.localeCompare(b.sort) || a.title.localeCompare(b.title))   // long ones first
            calendars = j.calendars; mondays = j.week === "monday"; events = j.events; index = map
        })
    }
    onMonthChanged: if (month) load()

    // runs bin/calendar and shows what changed
    function act(words: var, input: string, done: var): void {
        error = ""; busy = true
        Run.job(["calendar", ...words], input, (ok, text) => {
            busy = false
            if (!ok) error = text
            else { load(); remindSoon.restart() }
            if (done) done(ok, text)
        })
    }

    // --- the window
    Connections { target: Notices; function onCalendar() { root.show() } }
    function show(): void {
        error = ""
        Drops.close()
        if (!day) day = today
        else load()
        if (open) Windows.bring(Windows.ours("calendar"))
        open = true
    }
    function fresh(k: string, start: int): void {
        const now = k === today ? Math.min(23, Math.floor(minute / 60) + 1) * 60 : 540, at = start >= 0 ? start : now
        page = "event"
        draft = { title: "", allDay: false, first: k, last: at + 60 >= 1440 ? add(k, 1) : k, start: clockText(at), end: clockText(at + 60), repeat: "none", until: "", alarms: [10],
                  cal: calendars.find(c => c.kind === "own")?.id ?? "", place: "", notes: "", link: "", uid: "", rid: "" }
        show()
    }
    function edit(e: var, k: string): void { page = "event"; draft = e; show(); if (k) day = k }
    function leave(): void { page = "day"; draft = null; incoming = ""; error = "" }

    GlobalShortcut { appid: "hyprdots"; name: "calendar"; description: "Calendar"; onPressed: { if (root.open && Hyprland.activeToplevel !== Windows.ours("calendar")) root.show(); else if (root.open) root.open = false; else { root.leave(); root.day = root.today; root.show() } } }
    IpcHandler {
        target: "calendar"
        function open(what: string): void {
            root.leave()
            if (what) { root.page = "add"; root.incoming = what }
            root.show()
        }
    }

    // --- reminders, and new versions of the calendars that come from an address
    property var reminders: []
    property var told: []              // so a restart does not repeat them
    FileView {
        id: file
        path: Quickshell.statePath("reminders.json")
        blockLoading: true; printErrors: false
        onLoaded: { try { root.told = JSON.parse(text()) } catch (e) {} }
    }
    Timer { id: remindSoon; interval: 500; onTriggered: Run.job(["calendar", "reminders"], "", (ok, text) => { if (ok) { root.reminders = JSON.parse(text); root.remind() } }) }
    Timer {
        interval: 4000; running: true; repeat: true
        onTriggered: {
            interval = 3600000   // the first time soon after the start, then every hour
            Run.job(["calendar", "refresh"], "", (ok, text) => { if (ok && Number(text) > 0 && root.day) root.load(); remindSoon.restart() })
        }
    }
    onMinuteChanged: remind()          // also right after the laptop wakes up
    onTodayChanged: { if (day && day < today && !open) day = today; remindSoon.restart() }
    function remind(): void {
        const now = Date.now(), plain = t => t.replace(/&/g, "&amp;").replace(/</g, "&lt;")
        for (const r of reminders) {
            // not for something that has long begun, when the laptop was off
            if (r.at > now || told.includes(r.id) || now - Math.max(r.start, r.at) > 1800000) continue
            told = [...told, r.id].slice(-200)
            file.setText(JSON.stringify(told))
            const d = new Date(r.start), left = Math.round((r.start - now) / 60000), far = apart(today, key(d))
            const time = r.allDay ? (far <= 0 ? "today" : far === 1 ? "tomorrow" : Qt.formatDate(d, "dddd d MMMM"))
                : (far === 1 ? "tomorrow, " : far > 1 ? Qt.formatDate(d, "ddd d MMM, ") : "") + Theme.time(d) + (left > 0 && left < 60 ? ", in " + left + " min" : left <= 0 ? ", now" : "")
            Notices.add({ key: Notices.nextKey++, notification: null, app: "Calendar", tag: r.id, title: r.title, body: plain(time + (r.place ? "\n" + r.place : "")).replace(/\n/g, "<br>"),
                          icon: "", image: "", urgency: 1, count: 1, value: -1, seconds: 30, time: now, actions: false })
        }
    }
}
