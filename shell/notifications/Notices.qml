pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.common
import qs.drop

// takes notifications from programs and keeps them. The dropdown shows the ones that were not put away, the settings all of them
Singleton {
    id: root
    property var popups: []     // newest first: { key, notification or null, app, title, body, icon, image, urgency, count, value, until }
    property var history: []    // the same, newest first. done: put away, only the history still has it
    readonly property var fresh: history.filter(h => !h.done)
    readonly property int most: 1000
    property var folded: []     // apps whose notifications are collapsed in the dropdown
    property bool byApp: false  // how the history is grouped
    // the ones in the dropdown by app, the one with the newest first: { app, name, list }
    readonly property var groups: {
        const m = new Map()
        for (const h of fresh) { if (m.has(h.app)) m.get(h.app).list.push(h); else m.set(h.app, { app: h.app, name: nameOf(h), list: [h] }) }
        return [...m.values()]
    }
    function nameOf(e: var): string { return e.app === "hyprdots" ? "hyprdots" : DesktopEntries.heuristicLookup(e.desktop || e.app)?.name ?? (e.app || "Other") }
    function fold(app: string): void { folded = folded.includes(app) ? folded.filter(a => a !== app) : [...folded, app] }
    property int days: 30       // older ones are deleted, 0: never
    property int nextKey: 1
    property int unread: 0
    property bool quiet: false  // do not disturb: only critical ones pop up, the others go straight to the list
    property bool steered: false       // the ones on the screen are being answered with the keyboard
    onPopupsChanged: if (!popups.length) steered = false
    onSteeredChanged: if (steered) Drops.close(), Drops.bar = ""
    onQuietChanged: save()
    // --- quiet hours, and programs that may not pop up
    property bool timed: false
    property string from: "22:00"
    property string to: "07:00"
    property real skip: 0              // switched off by hand during the quiet hours: until then
    property var rules: ({})           // { program: "list" or "off" }
    property var seen: []              // programs that have sent something
    property bool resting: false       // it is one of the quiet hours
    readonly property bool still: quiet || resting
    readonly property string own: JSON.stringify({ timed, from, to, skip, rules, seen, days, folded, byApp })
    onOwnChanged: { if (loaded) rulesFile.setText(own); check() }
    onDaysChanged: if (loaded) older(days)
    Timer { interval: 3600000; repeat: true; running: true; onTriggered: root.older(root.days) }
    function minutes(text: string): int { const [h, m] = text.split(":").map(Number); return h * 60 + m }
    function check(): void {
        const now = new Date(), m = now.getHours() * 60 + now.getMinutes(), a = minutes(from), b = minutes(to)
        resting = timed && a !== b && (a < b ? m >= a && m < b : m >= a || m < b) && now.getTime() >= skip
    }
    function setStill(on: bool): void {
        if (on) { quiet = true; return }
        quiet = false
        if (!resting) return
        const end = new Date(); end.setHours(0, minutes(to), 0, 0)
        if (end.getTime() <= Date.now()) end.setDate(end.getDate() + 1)
        skip = end.getTime()
    }
    function rule(app: string, value: string): void { const r = Object.assign({}, rules); if (value === "show") delete r[app]; else r[app] = value; rules = r }
    Timer { interval: 15000; repeat: true; running: root.timed; onTriggered: root.check() }
    FileView {
        id: rulesFile
        path: Quickshell.statePath("quiet.json")
        blockLoading: true; printErrors: false
        onLoaded: { try { const j = JSON.parse(text()); for (const k of ["timed", "from", "to", "skip", "rules", "seen", "days", "folded", "byApp"]) if (j[k] !== undefined) root[k] = j[k] } catch (e) {} root.check() }
    }
    onHistoryChanged: save()

    // both survive a restart of the shell
    property bool loaded: false
    FileView {
        id: file
        path: Quickshell.statePath("notices.json")
        blockLoading: true; printErrors: false
        onLoaded: {
            try { const j = JSON.parse(text()); root.quiet = j.quiet ?? false; root.history = j.history ?? []; root.nextKey = 1 + Math.max(0, ...root.history.map(h => h.key)) } catch (e) {}
            root.loaded = true
            root.older(root.days)
        }
        onLoadFailed: root.loaded = true
    }
    function save(): void { if (loaded) file.setText(JSON.stringify({ quiet, history: history.map(h => Object.assign({}, h, { notification: null, image: "" })) })) }
    function remember(entry: var): void {
        // what our own scripts say about a value or a setting is not worth keeping
        if (entry.app === "hyprdots" && !entry.actions && !entry.copy) return
        history = [Object.assign({}, entry, { notification: null, image: "", done: false, title: entry.title.slice(0, 500), body: entry.body.slice(0, 5000) }), ...history.filter(h => h.key !== entry.key)].slice(0, most)
        if (Drops.name !== "notes") unread++
    }
    function away(key: int): void { history = history.map(h => h.key === key ? Object.assign({}, h, { done: true }) : h) }
    function clear(): void { history = history.map(h => h.done ? h : Object.assign({}, h, { done: true })); unread = 0 }
    function awayAll(app: string): void { history = history.map(h => h.done || h.app !== app ? h : Object.assign({}, h, { done: true })) }
    // for good
    function remove(keys: var): void { const gone = new Set(keys); history = history.filter(h => !gone.has(h.key)); unread = Math.min(unread, fresh.length) }
    function older(than: int): int {
        const end = Date.now() - than * 86400000, old = than > 0 ? history.filter(h => h.time < end).map(h => h.key) : []
        if (old.length) remove(old)
        return old.length
    }
    // what was copied when it came: a text, or the picture in the file
    function hasCopy(e: var): bool { return !!e.copy || /\.(png|jpe?g|webp)$/i.test(e.file ?? "") }
    function copyAgain(e: var): void {
        if (e.copy) Run.script("clip", "text", e.copy); else Run.script("clip", "picture", e.file)
        local("Copied", "")
    }
    // what a program says about itself, or else what kind of program it is
    function kind(e: var): string {
        if (e.file || e.copy) return "Captures"
        const said = (e.category ?? "").split(".")[0]
        if (["im", "email", "call", "presence"].includes(said)) return "Messages"
        if (["device", "network"].includes(said) || e.app === "hyprdots") return "System"
        if (said === "transfer") return "Downloads"
        if (e.app === "Calendar") return "Calendar"
        const c = DesktopEntries.heuristicLookup(e.desktop || e.app)?.categories ?? [], any = (...names) => names.some(n => c.includes(n))
        return any("Email", "InstantMessaging", "Chat", "IRCClient", "VideoConference", "Telephony") ? "Messages" : any("WebBrowser") ? "Web" : any("AudioVideo", "Audio", "Video", "Music") ? "Media"
            : any("Calendar") ? "Calendar" : any("System", "Settings", "PackageManager") ? "System" : "Programs"
    }

    function seconds(urgency: int): int { return urgency === NotificationUrgency.Critical ? 0 : urgency === NotificationUrgency.Low ? 4 : 8 }
    // expireTimeout is in milliseconds. 0 means "until it is closed", which only important ones and ones with buttons get: the others are kept in the list anyway
    function stay(n: var): real {
        if (n.urgency === NotificationUrgency.Critical) return 0
        if (n.expireTimeout > 0) return Math.max(2, Math.min(20, n.expireTimeout / 1000))
        return n.expireTimeout === 0 && n.actions.length ? 0 : seconds(n.urgency)
    }
    function tag(n: var): string { return n.hints["x-canonical-private-synchronous"] ?? n.hints["x-dunst-stack-tag"] ?? "" }

    function add(entry: var): void {
        if (entry.app && entry.app !== "hyprdots") {
            if (!seen.includes(entry.app)) seen = [entry.app, ...seen].slice(0, 40)
            const rule = rules[entry.app]
            if (rule) {
                if (rule === "list") remember(entry)
                if (entry.notification) entry.notification.dismiss()
                return
            }
        }
        // the same text again counts up, the same tag replaces
        const same = popups.find(p => p.app === entry.app && (entry.tag ? p.tag === entry.tag : p.title === entry.title && p.body === entry.body))
        if (same) {
            entry.count = entry.tag ? 1 : same.count + 1
            drop(same, false)
        }
        if (still && entry.urgency !== NotificationUrgency.Critical && entry.app !== "hyprdots") {
            remember(entry)
            if (entry.notification) entry.notification.dismiss()
            return
        }
        popups = [entry, ...popups]
        if (popups.length > 5) drop(popups[popups.length - 1], true)
    }
    function local(title: string, body: string): void {
        add({ key: nextKey++, notification: null, app: "hyprdots", tag: title, title, body, icon: "", image: "", urgency: 1, count: 1, value: -1, seconds: 4, time: Date.now(), actions: false })
    }
    function drop(entry: var, keep: bool): void {
        if (!popups.some(p => p.key === entry.key)) return
        popups = popups.filter(p => p.key !== entry.key)
        if (keep) remember(entry)
        if (entry.notification) entry.notification.dismiss()
    }
    function closeAll(): void { for (const p of [...popups].reverse()) drop(p, true) }
    function last(): void {
        if (!history.length) return
        const [entry, ...rest] = history
        history = rest; unread = Math.max(0, unread - 1)
        popups = [Object.assign({}, entry, { key: nextKey++, seconds: 8 }), ...popups].slice(0, 5)
    }

    NotificationServer {
        keepOnReload: false
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        actionsSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true
            const entry = {
                key: root.nextKey++, notification: n, time: Date.now(), actions: n.actions.length > 0, file: n.appName === "hyprdots" ? n.hints["x-hyprdots-file"] ?? "" : "", copy: n.appName === "hyprdots" ? n.hints["x-hyprdots-copy"] ?? "" : "", app: n.appName || n.desktopEntry, desktop: n.desktopEntry, category: String(n.hints["category"] ?? ""), tag: root.tag(n), title: n.summary, body: n.body,
                icon: n.appIcon, image: n.image, urgency: n.urgency, count: 1, value: n.hints["value"] ?? -1,
                seconds: root.stay(n)
            }
            // the program took it back, or sent a new version of it
            n.closed.connect(() => { entry.notification = null; root.drop(entry, true) })
            root.add(entry)
        }
    }

    GlobalShortcut { appid: "hyprdots"; name: "notifications-answer"; description: "Answer the notification on the screen"; onPressed: root.steered = !root.steered && root.popups.length > 0 }
    GlobalShortcut { appid: "hyprdots"; name: "notifications-close"; description: "Close all notifications"; onPressed: root.closeAll() }
    GlobalShortcut { appid: "hyprdots"; name: "notifications"; description: "Notifications so far"; onPressed: { const s = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]; Drops.at = s.width; if (Drops.name === "notes") Drops.close(); else { Drops.screen = s; Drops.name = "notes" } } }
    GlobalShortcut { appid: "hyprdots"; name: "notifications-last"; description: "Last notification again"; onPressed: root.last() }
}
