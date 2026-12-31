pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.common
import qs.drop
import qs.settings

// launcher, window switcher and power menu: all of them are lists in the same window
Singleton {
    id: root

    MenuWindow { id: window }

    function toggle(name: string, open: var): void { if (window.open && window.name === name) window.hide(); else open() }

    // --- launcher
    readonly property int programs: DesktopEntries.applications.values.length   // read them now, not at the first key press
    property var launches: ({})
    FileView {
        id: launchFile
        path: Quickshell.statePath("launches.json")
        printErrors: false
        blockLoading: true
        onLoaded: { try { root.launches = JSON.parse(text()) } catch (e) { root.launches = {} } }
    }
    function start(app: var): void {
        const next = Object.assign({}, launches)
        next[app.id] = (next[app.id] ?? 0) + 1
        launches = next
        launchFile.setText(JSON.stringify(next))
        if (app.runInTerminal) Run.terminal(app.command, app.workingDirectory)
        else Run.command(app.command, app.workingDirectory)
    }
    function launcher(): void {
        window.present({
            name: "launcher", prompt: Theme.ic.launcher ?? "", search: "Search…",
            rows: () => DesktopEntries.applications.values.filter(a => !a.noDisplay).map(a => ({
                text: a.name, more: [a.genericName, a.keywords.join(" "), a.id].join(" "),
                icon: a.icon, score: launches[a.id] ?? 0, run: () => start(a)
            })),
            // nothing fits: run it as a command
            other: text => ({ text: "Run  " + text, run: () => Run.command(["sh", "-c", text], "") })
        })
    }

    // --- windows, the last used first and the one before it chosen
    function windows(): void {
        Hyprland.refreshToplevels()
        wait.restart()
    }
    Timer {   // the answer from Hyprland takes a moment
        id: wait
        interval: 30
        onTriggered: {
            const order = w => w.lastIpcObject?.focusHistoryID ?? 999
            const list = Hyprland.toplevels.values.filter(w => w.workspace).sort((a, b) => order(a) - order(b))
            window.present({
                name: "windows", prompt: Theme.ic.ws_occupied ?? "", search: "Switch to…", start: list.length > 1 ? 1 : 0,
                rows: () => list.map(w => {
                    const kind = w.lastIpcObject?.class ?? w.wayland?.appId ?? ""
                    return { text: w.title || kind, more: kind, icon: DesktopEntries.heuristicLookup(kind)?.icon ?? "",
                             side: w.workspace.name.replace(/^special:.*/, "scratch"),
                             run: () => Hyprland.dispatch('hl.dsp.focus({ window = "address:0x' + w.address.replace(/^0x/, "") + '" })') }
                })
            })
        }
    }

    // --- power
    function confirm(question: string, yes: var): void {
        window.present({ name: "confirm", prompt: question, width: 288, rows: () => [{ text: "No", run: () => {} }, { text: "Yes", run: yes }] })
    }
    function power(): void {
        const ask = (label, glyph, what) => ({ text: label, glyph: glyph, more: what === "sleep" ? "suspend" : "", stay: true, run: () => confirm(label + "?", () => Run.script("power", what)) })
        window.present({ name: "power", prompt: Theme.ic.power ?? "Power", width: 288, rows: () => [
            { text: "Lock", glyph: Theme.ic.lock, run: () => Run.script("lock") },
            ask("Log out", Theme.ic.logout, "logout"), ask("Sleep", Theme.ic.suspend, "sleep"),
            ask("Reboot", Theme.ic.reboot, "reboot"), ask("Shut down", Theme.ic.power, "shutdown")
        ] })
    }

    // --- capture
    CapturePanel { id: capturing; onAsk: (kind, words) => { if (kind === "area") { area.words = words; area.present() } else root.pickWindow(words) } }
    AreaPicker { id: area; property var words: []; onChosen: where => Run.script(...words, "at=" + where) }
    // a picture needs a window that can be seen, a recording works with all of them
    function pickWindow(words: var): void {
        const seen = Hyprland.monitors.values.map(m => m.activeWorkspace?.id), order = w => w.lastIpcObject?.focusHistoryID ?? 999
        const list = Hyprland.toplevels.values.filter(w => w.workspace && (words[0] === "record" || seen.includes(w.workspace.id))).sort((a, b) => order(a) - order(b))
        window.present({
            name: "pick", prompt: Theme.ic.ws_occupied ?? "", search: list.length ? "Window…" : "No windows",
            rows: () => list.map(w => { const kind = w.lastIpcObject?.class ?? w.wayland?.appId ?? ""; return { text: w.title || kind, more: kind, icon: DesktopEntries.heuristicLookup(kind)?.icon ?? "", side: w.workspace.name.replace(/^special:.*/, "scratch"),
                                    run: () => Run.script(...words, "at=0x" + w.address.replace(/^0x/, "")) } })
        })
    }
    // --- one search for everything
    SearchPanel { id: searching }
    TextPicker {}
    // --- clipboard
    property var clips: []
    function clipboard(): void {
        Run.job(["clip", "json"], "", (ok, text) => {
            try { clips = JSON.parse(text) } catch (e) { clips = [] }
            window.present({
                name: "clipboard", help: clips.length ? [[["Delete"], "Remove"]] : [], prompt: Theme.ic.clipboard ?? "", search: clips.length ? "Search…" : "Nothing copied yet", width: 640,
                rows: () => clips.map(c => ({ text: c.text, side: c.side ?? "", picture: c.picture ?? "", run: () => Run.script("clip", "copy", c.id),
                                              remove: () => { clips = clips.filter(o => o.id !== c.id); Run.job(["clip", "delete", c.id], "", null) } }))
                    .concat(clips.length ? [{ text: "Clipboard history", glyph: Theme.ic.set_history, run: () => Settings.show("Clipboard") }, { text: "Forget everything", glyph: Theme.ic.trash, run: () => confirm("Forget all of it?", () => Run.script("clip", "wipe")), stay: true }] : [])
            })
        })
    }

    // --- keys, see hypr/keys.lua
    component Key: GlobalShortcut { appid: "hyprdots" }
    Key { name: "launcher"; description: "Launcher"; onPressed: root.toggle("launcher", root.launcher) }
    Key { name: "windows"; description: "Window switcher"; onPressed: window.open && window.name === "windows" ? window.step(1) : root.windows() }
    Key { name: "power"; description: "Power menu"; onPressed: root.toggle("power", root.power) }
    Key { name: "capture"; description: "Capture"; onPressed: { if (capturing.open) return capturing.hide(); window.hide(); capturing.present() } }
    Key { name: "search"; description: "Search everything"; onPressed: { if (searching.open) return searching.hide(); window.hide(); searching.present() } }
    Key { name: "clipboard"; description: "Clipboard history"; onPressed: root.toggle("clipboard", root.clipboard) }
    Key { name: "bar"; description: "Bar with the keyboard"; onPressed: { const s = Hyprland.focusedMonitor?.name ?? ""; const to = Drops.bar ? "" : s; Drops.close(); Drops.bar = to } }
    Key { name: "keys"; description: "List of keys"; onPressed: Settings.toggle("Keybinds") }
    Key { name: "theme"; description: "Theme"; onPressed: Settings.toggle("Theme") }
    Key { name: "settings"; description: "Laptop settings"; onPressed: Settings.toggle("Overview") }
    Key { name: "night"; description: "Night light"; onPressed: Settings.toggle("Screen") }
}
