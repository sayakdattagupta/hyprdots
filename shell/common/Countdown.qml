pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common
import qs.notifications

// timers from the search: "timer 10m", "timer 1h30 pasta", "timer 18:30 call". They survive a restart of the shell
Singleton {
    id: root
    property var list: []              // { id, name, start, end, clock }, the next one first
    property real now: Date.now()
    readonly property var next: list[0] ?? null
    FileView {
        id: file
        path: Quickshell.statePath("timers.json")
        blockLoading: true; printErrors: false
        onLoaded: { try { root.list = JSON.parse(text()) } catch (e) {} root.tick() }
    }
    function keep(all: var): void { list = [...all].sort((a, b) => a.end - b.end || a.id - b.id); file.setText(JSON.stringify(list)); now = Date.now() }

    function length(ms: real): string {
        const s = Math.round(ms / 1000), h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), rest = s % 60
        return [h ? h + " h" : "", m ? m + " min" : "", rest && !h ? rest + " s" : ""].filter(t => t).join(" ") || "0 s"
    }
    function left(t: var): string {    // seconds only near the end
        const s = Math.max(0, Math.ceil((t.end - now) / 1000))
        return s >= 3600 ? Math.floor(s / 3600) + ":" + String(Math.floor(s % 3600 / 60)).padStart(2, "0") + " h" : s > 600 ? Math.ceil(s / 60) + " min" : Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
    }
    // null when there is no time in it. A number without a unit are minutes
    function read(text: string): var {
        const m = text.trim().match(/^timers?\s+(.+)$/i)
        if (!m) return null
        let rest = m[1]
        const at = rest.match(/^(?:at\s+)?(\d{1,2}):(\d{2})\s*(am|pm)?(?:\s+(.*))?$/i)
        if (at) {
            const h = at[3] ? Number(at[1]) % 12 + (/pm/i.test(at[3]) ? 12 : 0) : Number(at[1])
            if (h > 23 || Number(at[2]) > 59) return null
            const d = new Date(); d.setHours(h, Number(at[2]), 0, 0)
            if (d.getTime() <= Date.now()) d.setDate(d.getDate() + 1)
            return { ms: d.getTime() - Date.now(), end: d.getTime(), name: (at[4] ?? "").trim(), clock: true }
        }
        let ms = 0, found = false
        for (;;) {
            const part = rest.match(/^(\d+(?:[.,]\d+)?)\s*(hours?|hrs?|h|minutes?|mins?|m|seconds?|secs?|s)(?![a-z])\s*/i)
            if (!part) break
            const unit = part[2][0].toLowerCase()
            ms += Number(part[1].replace(",", ".")) * (unit === "h" ? 3600000 : unit === "m" ? 60000 : 1000)
            rest = rest.slice(part[0].length); found = true
            const minutes = unit === "h" ? rest.match(/^(\d{1,2})(?=\s|$)\s*/) : null      // 1h30
            if (minutes) { ms += Number(minutes[1]) * 60000; rest = rest.slice(minutes[0].length); break }
        }
        const bare = found ? null : rest.match(/^(\d+(?:[.,]\d+)?)(?=\s|$)\s*/)
        if (bare) { ms = Number(bare[1].replace(",", ".")) * 60000; rest = rest.slice(bare[0].length); found = true }
        return found && ms >= 1000 && ms <= 7 * 86400000 ? { ms, end: 0, name: rest.trim(), clock: false } : null
    }
    function start(t: var): void {
        const begin = Date.now()
        keep([...list, { id: begin, name: t.name.slice(0, 80), start: begin, end: t.end || begin + t.ms, clock: t.clock }])
    }
    function stop(id: real): void { keep(list.filter(t => t.id !== id)) }
    function more(id: real, ms: real): void { keep(list.map(t => t.id === id ? Object.assign({}, t, { end: t.end + ms }) : t)) }

    function tick(): void {
        now = Date.now()
        const over = list.filter(t => t.end <= now)
        if (!over.length) return
        keep(list.filter(t => t.end > now))
        for (const t of over) {
            const late = now - t.end > 60000      // the laptop was asleep or off
            Notices.add({ key: Notices.nextKey++, notification: null, app: "hyprdots", tag: "timer " + t.id, title: t.name || "Timer",
                          body: t.clock || late ? "It was due at " + Qt.formatTime(new Date(t.end), "HH:mm") : length(t.end - t.start) + " are over", icon: "", image: "", urgency: 1, count: 1, value: -1, seconds: 0, time: now, actions: false })
        }
        Run.command(["pw-play", "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"], "")
    }
    Timer { interval: 1000; repeat: true; running: root.list.length > 0; onTriggered: root.tick() }
}
