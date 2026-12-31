pragma Singleton
import QtQuick
import Quickshell
import qs.common

// the look that is set, the saved ones, and trying values before they are saved
Singleton {
    id: root
    property var now: ({})         // NAME: value, everything as text
    property var looks: []
    property string current: ""    // the look that matches exactly
    property var palettes: []
    property string error: ""
    property var past: []          // for undo
    property bool busy: false
    property var waiting: null
    readonly property bool ready: now.PALETTE !== undefined

    function number(key: string): real { return Number(now[key] ?? 0) }
    function on(key: string): bool { return now[key] === "on" }
    function part(key: string, i: int): string { return (now[key] ?? "off smooth").split(" ")[i] }

    readonly property string picture: Theme.t.wallpaper ?? ""      // the first palette is made from it
    property string drawn: ""
    onPictureChanged: if (palettes.length) load()
    function load(): void {
        Run.job(["look", "json"], "", (ok, text) => {
            if (!ok) { error = text; return }
            try { const j = JSON.parse(text); if (!busy && !waiting) now = j.now; looks = j.looks; current = j.current } catch (e) {}
        })
        if (!palettes.length || drawn !== picture) { drawn = picture; Run.job(["palettes"], "", (ok, text) => { try { palettes = JSON.parse(text) } catch (e) {} }) }
    }

    // --- trying: Hyprland and the shell show it at once, nothing is written
    property var tried: ({})
    property Sender sender: Sender { command: code => ["hyprctl", "eval", code] }
    function preview(key: string, value: var): void {
        const name = key.toLowerCase()
        tried = Object.assign({}, tried, { [name]: value })
        Theme.tryOut({ [name]: value })
        const list = Object.entries(tried).map(([k, v]) => k + " = " + (typeof v === "number" ? v : Run.lua(String(v))))
        sender.send("RELOOK({ " + list.join(", ") + " })")
    }

    // --- saving. While one change is written the next ones collect
    function set(values: var): void {
        const text = {}
        for (const k in values) text[k] = String(values[k])
        if (Object.keys(text).every(k => text[k] === now[k])) return
        past = past.concat([now]).slice(-40)
        push(text)
    }
    function push(text: var): void {
        now = Object.assign({}, now, text)
        waiting = Object.assign({}, waiting ?? {}, text)
        write()
    }
    function write(): void {
        if (busy || !waiting) return
        const words = Object.entries(waiting).reduce((all, pair) => all.concat(pair), [])
        waiting = null; busy = true; error = ""
        Run.job(["look", "set", ...words], "", (ok, text) => {
            busy = false; tried = ({})
            if (!ok) { error = text; Theme.trial = {}; sender.send("RELOOK()") }
            if (waiting) write(); else load()
        })
    }
    function undo(): void {
        if (!past.length) return
        const before = past[past.length - 1], back = {}
        past = past.slice(0, -1)
        for (const k in before) if (before[k] !== now[k]) back[k] = before[k]
        push(back)
    }
    function apply(name: string): void { const look = looks.find(l => l.name === name); if (look) set(look.values) }
    function manage(words: var): void { Run.job(["look", ...words], "", (ok, text) => { error = ok ? "" : text; load() }) }
}
