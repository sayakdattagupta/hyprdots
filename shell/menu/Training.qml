pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// learning the shortcuts: what can be asked, and how well it went so far. TrainingPanel shows it
Singleton {
    id: root
    property bool open: false
    property var known: ({})           // { "Overview": [right, wrong] }
    property var all: []               // { about, group, keys: ["MOD + O"] }
    function start(): void { open = true }
    IpcHandler { target: "training"; function open(): void { root.start() } }
    FileView {
        id: file
        path: Quickshell.statePath("training.json")
        blockLoading: true; printErrors: false
        onLoaded: { try { root.known = JSON.parse(text()) } catch (e) {} }
    }
    readonly property var daily: ["Terminal", "Search", "Overview", "Close window", "Files", "Fullscreen", "Power menu", "Lock", "Settings", "Notifications", "Clipboard history", "Window switcher", "Screenshot of an area or window", "Focus left", "Focus right", "Focus up", "Focus down", "Move window left", "Move window right", "Hide window", "Float or tile"]
    readonly property var sets: ({
        daily: q => daily.includes(q.about) || /^(Go|Move window) to workspace [1-4]$/.test(q.about),
        windows: q => ["Windows", "Move around", "Scratchpad"].includes(q.group),
        workspaces: q => q.group === "Workspaces",
        weak: q => weak(q),
        everything: () => true
    })
    function weak(q: var): bool { const k = known[q.about] ?? [0, 0]; return k[1] > 0 && k[0] < 2 * k[1] }
    function count(name: string): int { return all.filter(sets[name]).length }
    readonly property int learned: all.filter(q => (known[q.about]?.[0] ?? 0) > 0 && !weak(q)).length

    function load(done: var): void {
        Run.job(["keys", "json"], "", (ok, text) => {
            if (!ok) return
            const out = []
            try {
                for (const g of JSON.parse(text)) for (const r of g.rows) {
                    const keys = (r.raw ?? []).filter(k => !/mouse|XF86/.test(k))
                    if (!keys.length || g.name === "Resize mode") continue
                    if (g.name === "Workspaces") for (const k of keys) out.push({ about: r.about.replace("1 to 10", (Number(k.slice(-1)) || 10)), group: g.name, keys: [k] })
                    else out.push({ about: r.about, group: g.name, keys })
                }
            } catch (e) { return }
            all = out; done()
        })
    }
    // what was wrong before, or never asked, comes more often
    function choose(name: string, n: int): var {
        const from = all.filter(sets[name]).map(q => { const k = known[q.about] ?? [0, 0]; return { q, sort: Math.random() / (1 + 3 * k[1] / (k[0] + 1) + (k[0] + k[1] ? 0 : 1)) } })
        return from.sort((a, b) => a.sort - b.sort || (a.q.about < b.q.about ? -1 : 1)).slice(0, n).map(x => x.q)
    }
    function note(about: string, right: bool): void {
        const k = known[about] ?? [0, 0]
        known = Object.assign({}, known, { [about]: right ? [k[0] + 1, k[1]] : [k[0], k[1] + 1] })
        file.setText(JSON.stringify(known))
    }
    function forget(): void { known = ({}); file.setText("{}") }
    function same(a: string, b: string): bool {
        const parts = k => k.toUpperCase().replace("MOD", Theme.t.mod ?? "SUPER").split(" + ").sort().join("+")
        return parts(a) === parts(b)
    }
    // "MOD + SHIFT + Return" as it stands on the keys
    readonly property var nice: ({ MOD: Theme.mod, SUPER: "Super", CTRL: "Ctrl", ALT: "Alt", SHIFT: "Shift", Return: "Enter", Escape: "Esc", semicolon: ";", minus: "-", grave: "`", equal: "=", slash: "/", backslash: "\\", comma: ",", period: ".", apostrophe: "'", bracketleft: "[", bracketright: "]", space: "Space", left: "←", right: "→", up: "↑", down: "↓", Prior: "PgUp", Next: "PgDn", BackSpace: "Backspace" })
    function shown(keys: string): var { return keys.split(" + ").map(k => nice[k] ?? k) }
}
