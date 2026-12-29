pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.common
import qs.notifications

// launcher, window switcher, power and theme menu: all of them are lists in the same window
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
        const ask = (label, glyph, what) => ({ text: label, glyph: glyph, stay: true, run: () => confirm(label + "?", () => Run.script("power", what)) })
        window.present({ name: "power", prompt: Theme.ic.power ?? "Power", width: 288, rows: () => [
            { text: "Lock", glyph: Theme.ic.lock, run: () => Run.script("lock") },
            ask("Log out", Theme.ic.logout, "logout"), ask("Suspend", Theme.ic.suspend, "suspend"),
            ask("Reboot", Theme.ic.reboot, "reboot"), ask("Shut down", Theme.ic.power, "shutdown")
        ] })
    }

    // --- theme, a short version until the settings panel is there
    function theme(): void {
        window.present({ name: "theme", prompt: Theme.ic.theme ?? "Theme", width: 384, rows: () => [
            { text: "Palette", side: Theme.t.palette ?? "", stay: true, run: () => list.ask("palette", [Run.root + "/theme/apply.sh", "--list"]) },
            { text: "Wallpaper", side: (Theme.t.wallpaper ?? "").replace(/.*\//, ""), stay: true, run: () => list.ask("wallpaper", ["ls", Run.root + "/walls"]) },
            { text: "Edit theme.conf", run: () => Run.terminal(["sh", "-c", '${EDITOR:-nano} "$1"; "$2"', "sh", Run.root + "/theme/theme.conf", Run.root + "/theme/apply.sh"], "") }
        ] })
    }
    Process {
        id: list
        property string what
        function ask(kind, words) { what = kind; command = words; running = true }
        stdout: StdioCollector {
            onStreamFinished: {
                const names = text.split("\n").filter(n => n), what = list.what
                const now = what === "palette" ? Theme.t.palette : (Theme.t.wallpaper ?? "").replace(/.*\//, "")
                window.present({ name: what, prompt: what, width: 384, search: "Search…", start: Math.max(0, names.indexOf(now)), rows: () => names.map(n => ({
                    text: n, side: n === now ? "current" : "",
                    run: () => what === "palette" ? Run.script("theme-set", "PALETTE", n) : Run.script("wallpaper", "set", Run.root + "/walls/" + n)
                })) })
            }
        }
    }

    // --- keys, see hypr/keys.lua
    component Key: GlobalShortcut { appid: "hyprdots" }
    Key { name: "launcher"; description: "Launcher"; onPressed: root.toggle("launcher", root.launcher) }
    Key { name: "windows"; description: "Window switcher"; onPressed: window.open && window.name === "windows" ? window.step(1) : root.windows() }
    Key { name: "power"; description: "Power menu"; onPressed: root.toggle("power", root.power) }
    Key { name: "theme"; description: "Theme menu"; onPressed: root.toggle("theme", root.theme) }
    Key { name: "settings"; description: "Laptop settings"; onPressed: Notices.local("Laptop settings", "They come with stage 2.") }
    Key { name: "night"; description: "Night light"; onPressed: Notices.local("Night light", "It comes with stage 2.") }
}
