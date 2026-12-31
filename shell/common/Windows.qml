pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// hiding windows and bringing them back, and how our own windows open: floating, or beside the others
Singleton {
    id: root
    readonly property var hidden: Hyprland.toplevels.values.filter(w => w.workspace?.name === "special:scratch")
    property var beside: ({})          // { settings: true }, kept for the next time
    FileView {
        id: file
        path: Quickshell.statePath("windows.json")
        blockLoading: true; printErrors: false
        onLoaded: { try { root.beside = JSON.parse(text()) } catch (e) {} }
    }

    function id(w: var): string { return "address:0x" + w.address.replace(/^0x/, "") }
    function ours(name: string): var { return Hyprland.toplevels.values.find(w => w.title.trim() === "hyprdots " + name) ?? null }
    // the window rule makes it float by its exact title, the space at the end keeps it from doing so
    function title(name: string): string { return "hyprdots " + name + (beside[name] ? " " : "") }

    function hide(w: var): void {
        if (!w) return
        Hyprland.dispatch('hl.dsp.window.move({ workspace = "special:scratch", follow = false, window = "' + id(w) + '" })')
        Hyprland.refreshToplevels()
    }
    function bring(w: var): void {     // to the workspace you are on
        if (!w) return
        const it = 'window = "' + id(w) + '"', here = Hyprland.focusedWorkspace?.id ?? 1
        if (w.workspace?.id !== here) Hyprland.dispatch("hl.dsp.window.move({ workspace = " + here + ", follow = false, " + it + " })")
        Hyprland.dispatch("hl.dsp.focus({ " + it + " })")
        if (w.lastIpcObject?.floating ?? true) Hyprland.dispatch('hl.dsp.window.alter_zorder({ mode = "top", ' + it + " })")
        Hyprland.refreshToplevels()
    }
    function go(w: var): void {        // to where it is, a hidden one comes here
        if (!w) return
        if (w.workspace?.name === "special:scratch") return bring(w)
        const it = 'window = "' + id(w) + '"'
        Hyprland.dispatch("hl.dsp.focus({ " + it + " })")
        if (w.lastIpcObject?.floating) Hyprland.dispatch('hl.dsp.window.alter_zorder({ mode = "top", ' + it + " })")
    }
    // the window of an app that was used last. Names: what the app calls itself, and its desktop entry
    function of(app: string, desktop: string): var {
        const entry = DesktopEntries.heuristicLookup(desktop || app)
        const names = [app, desktop, entry?.id, entry?.startupClass].filter(n => n).map(n => n.toLowerCase())
        const kind = w => w.lastIpcObject?.class || w.wayland?.appId || ""
        return Hyprland.toplevels.values.filter(w => { const k = kind(w); return k !== "" && (names.includes(k.toLowerCase()) || entry && DesktopEntries.heuristicLookup(k)?.id === entry.id) })
            .sort((a, b) => (a.lastIpcObject?.focusHistoryID ?? 999) - (b.lastIpcObject?.focusHistoryID ?? 999))[0] ?? null
    }
    function place(name: string, aside: bool, width: int, height: int): void {
        beside = Object.assign({}, beside, { [name]: aside })
        file.setText(JSON.stringify(beside))
        const w = ours(name)
        if (!w) return
        const it = 'window = "' + id(w) + '"'
        Hyprland.dispatch('hl.dsp.window.float({ action = "' + (aside ? "unset" : "set") + '", ' + it + " })")
        if (!aside) {
            Hyprland.dispatch("hl.dsp.window.resize({ x = " + width + ", y = " + height + ", " + it + " })")
            Hyprland.dispatch("hl.dsp.window.center({ " + it + " })")
        }
        Hyprland.refreshToplevels()
    }
}
