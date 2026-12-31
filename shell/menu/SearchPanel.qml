import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.common
import qs.settings
import "match.js" as Match

// one search for programs, files, windows, the scratchpad and the clipboard, and it calculates. bin/search does files and sums
Overlay {
    id: root
    WlrLayershell.namespace: "hyprdots-menu"
    boxWidth: 760
    help: faces ? [[["PgDn"], "Next group"], [["Ctrl", "T"], "Skin tone"]]
        : ({ files: [[["Ctrl", "Enter"], "Open folder"], [["Ctrl", "C"], "Copy path"]], clips: [[["Delete"], "Remove"]], all: [[["Tab"], "Next kind"], [[":"], "Emoji"], [["Ctrl", "Enter"], "Open folder"]] })[kind] ?? [[["Tab"], "Next kind"]]
    readonly property var kinds: [{ value: "all", text: "All" }, { value: "apps", text: "Apps" }, { value: "files", text: "Files" }, { value: "settings", text: "Settings" }, { value: "keys", text: "Shortcuts" }, { value: "clips", text: "Clipboard" }, { value: "scratch", text: "Scratchpad" }, { value: "emoji", text: "Emoji" }]
    readonly property bool faces: kind === "emoji" || kind === "all" && typed[0] === ":"      // ":laugh" finds them from everywhere
    property string kind: "all"
    readonly property string typed: field.text.trim()
    property var clips: []
    property var settings: []          // these do not change while the shell runs
    property var keys: []
    property int asked: 0
    property var found: ({ n: 0, sum: null, files: [] })
    readonly property bool pending: found.n !== asked
    property bool moved: false         // chosen by hand, otherwise it stays on the first line
    property bool eager: false         // Enter came before the answer
    property string at: ""             // the chosen line, by its key

    function present(): void {
        kind = "all"; field.text = ""; clips = []; found = { n: asked, sum: null, files: [] }; moved = false; eager = false; at = ""
        Hyprland.refreshToplevels()
        Run.job(["clip", "json"], "", (ok, text) => { try { clips = JSON.parse(text) } catch (e) { clips = [] } })
        if (!settings.length) Run.job(["settings-list"], "", (ok, text) => { if (ok) settings = JSON.parse(text) })
        Run.job(["keys", "json"], "", (ok, text) => { if (ok) keys = JSON.parse(text) })
        show()
        field.forceActiveFocus()
    }
    function turn(by: int): void { const names = kinds.map(k => k.value); kind = names[(names.indexOf(kind) + by + names.length) % names.length] }
    onKindChanged: { moved = false; ask() }
    onTypedChanged: { moved = false; ask() }     // not the field's own signal, "typed" would still be the old text

    // --- files and sums
    Process {   // only runs while the window is open, and reads the folders new each time
        id: finder
        command: [Run.root + "/bin/search"]
        running: root.open
        stdinEnabled: true
        onStarted: root.ask()
        stdout: SplitParser {
            onRead: line => {
                const answer = JSON.parse(line)
                if (answer.n < root.asked && root.found.n) return
                root.found = answer
                if (root.eager && !root.pending) { root.eager = false; root.accept(false) }
            }
        }
    }
    function ask(): void {
        eager = false
        if (!finder.running || faces) return
        asked++
        finder.write(JSON.stringify({ n: asked, q: typed, files: kind === "files" ? 40 : kind === "all" && typed.length > 1 ? 6 : 0, deep: kind === "files" ? 40 : 3 }) + "\n")
    }

    // --- what there is
    function sign(f: var): string {
        if (f.folder) return Theme.ic.f_folder ?? ""
        const end = f.name.toLowerCase().split(".").pop()
        const kinds = { image: "png jpg jpeg gif webp svg avif heic bmp tiff", video: "mp4 mkv webm mov avi", audio: "mp3 flac ogg opus wav m4a aac", pdf: "pdf epub", doc: "doc docx odt rtf", sheet: "xls xlsx ods csv",
                        slides: "ppt pptx odp", zip: "zip gz xz zst 7z rar tar bz2", code: "py js ts lua qml sh c h cpp rs go java html css json toml yaml yml" }
        for (const k in kinds) if (kinds[k].split(" ").includes(end)) return Theme.ic["f_" + k] ?? ""
        return Theme.ic.f_file ?? ""
    }
    // how well a name fits: 70 is it, 60 begins with it, 45 a word does, 12 somewhere inside, 8 only in the keywords, 0 not at all
    function fit(name: string, more: string): real {
        const needle = typed.toLowerCase(), words = needle.split(/\s+/), text = name.toLowerCase(), starts = (hay, w) => hay.split(/[\s\-_.,:;()\/\[\]"']+/).some(part => part.startsWith(w))
        if (text === needle) return 70
        if (text.startsWith(needle)) return 60
        if (words.every(w => starts(text, w) || text.includes(" " + w))) return 45
        if (words.every(w => text.includes(w))) return 12
        const all = text + " " + more.toLowerCase()
        return words.every(w => starts(all, w)) ? 8 : 0
    }
    // the ones that fit, best first. Only when there are none, letters in the right order will do
    function pick(list: var, name: var, more: var, use: var): var {
        const needle = typed.toLowerCase()
        let out = list.map(one => ({ one, fits: fit(name(one), more(one)) })).filter(o => o.fits > 0)
        if (!out.length && needle.length > 1) out = list.map(one => ({ one, fits: 0, points: Match.match(needle, name(one).toLowerCase()) })).filter(o => o.points > needle.length * 5)
        for (const o of out) o.points = (o.points ?? o.fits) + Math.min(12, use(o.one)) - name(o.one).length * 0.05
        return out.sort((a, b) => b.points - a.points || name(a.one).localeCompare(name(b.one))).map(o => o.one)
    }
    function programs(): var {
        const list = DesktopEntries.applications.values.filter(a => !a.noDisplay), use = a => Menus.launches[a.id] ?? 0
        const sorted = typed ? pick(list, a => a.name, a => [a.genericName, a.keywords.join(" "), a.id].join(" "), use) : [...list].sort((a, b) => use(b) - use(a) || a.name.localeCompare(b.name))
        return sorted.map(a => ({ key: "app " + a.id, type: "app", fits: typed ? fit(a.name, [a.genericName, a.keywords.join(" "), a.id].join(" ")) : 0, text: a.name, side: a.genericName, icon: a.icon, run: () => Menus.start(a) }))
    }
    function stashed(w: var): bool { return w.workspace?.name === "special:scratch" || (w.lastIpcObject?.tags ?? []).some(t => t.replace(/\*$/, "") === "scratch") }
    function windows(scratch: bool): var {
        const kind = w => w.lastIpcObject?.class ?? w.wayland?.appId ?? ""
        const list = Hyprland.toplevels.values.filter(w => w.workspace && stashed(w) === scratch)
        return (typed ? pick(list, w => w.title || kind(w), kind, w => 0) : list).map(w => {
            const id = "address:0x" + w.address.replace(/^0x/, ""), focus = 'hl.dsp.focus({ window = "' + id + '" })'
            return { key: "window " + id, type: scratch ? "scratch" : "window", fits: typed ? fit(w.title || kind(w), kind(w)) : 0, text: w.title || kind(w), side: scratch ? "scratchpad" : "workspace " + w.workspace.name, icon: DesktopEntries.heuristicLookup(kind(w))?.icon ?? "",
                     run: () => { if (scratch) Windows.bring(w); else Hyprland.dispatch(focus) } }
        })
    }
    function options(): var {
        const all = [], about = { Backup: "save files encrypt cloud restore copy", Printing: "printer paper type size photo glossy plain quality duplex", Connected: "devices usb drive stick eject phone bluetooth", Webcam: "camera test", Phone: "android mobile screen mirror camera microphone usb debugging photos", Scanning: "scanner scan area select preview dpi resolution document" }     // their cards are called like the device
        for (const g of Settings.groups) for (const p of g.pages) all.push({ title: p, page: p, words: g.name + " " + (about[p] ?? ""), icon: g.icon, side: g.pages.length > 1 ? g.name : "", whole: true })
        for (const s of settings) { const g = Settings.groups.find(g => g.pages.includes(s.page)); if (g) all.push({ title: s.title, page: s.page, words: s.words + " " + s.page + " " + g.name, icon: g.icon, side: g.name === s.page ? s.page : g.name + ", " + s.page, whole: false }) }
        return (typed ? pick(all, s => s.title, s => s.words, s => s.whole ? 3 : 0) : all.filter(s => s.whole)).map(s => ({ key: "setting " + s.page + " " + s.title + s.whole, type: "setting", fits: typed ? fit(s.title, s.words) : 0, text: s.title, side: s.side, glyph: Theme.ic["set_" + s.icon] ?? "",
            run: () => { if (s.whole) Settings.show(s.page); else Settings.reveal(s.page, s.title) } }))
    }
    function shortcuts(): var {
        const all = []
        const also = { "Power menu": "reboot restart shut down shutdown turn off log out suspend sleep", "Lock": "screen", "Hide window": "minimise minimize", "Files": "file manager folders", "Copy text from the screen": "ocr read recognise recognize extract", "Screenshots and recording": "record video webcam screenshot" }
        for (const g of keys) for (const k of g.rows) all.push({ about: k.about, run: k.run, also: also[k.about] ?? "", words: (also[k.about] ?? "") + " " + g.name + " shortcut key " + k.keys.map(c => c.join("+") + " " + c.join(" ")).join(" "), keys: k.keys.map(c => c.join("+")).join("  ") })
        // "reboot" means the power menu, not a file with that name
        const meant = k => { const names = k.also.split(" "); return k.also !== "" && typed.toLowerCase().split(/\s+/).every(w => w.length > 2 && names.some(n => n.startsWith(w)) || names.includes(w)) }
        const combo = typed.includes("+") ? typed.toLowerCase().split("+").map(t => t.trim()).filter(t => t) : []     // "alt+m": what is on this key
        const exactly = k => k.keys.split("  ").some(c => c.split("+").length === combo.length)
        const list = combo.length ? all.filter(k => k.keys.toLowerCase().split("  ").some(c => { const parts = c.split("+"); return combo.every(q => parts.includes(q)) })) : typed ? pick(all, k => k.about, k => k.words, k => meant(k) ? 12 : 0) : all
        const sorted = typed && !combo.length ? [...list.filter(meant), ...list.filter(k => !meant(k))] : combo.length ? [...list.filter(exactly), ...list.filter(k => !exactly(k))] : list
        return sorted.map(k => ({ key: "key " + k.about + k.keys, type: k.run ? "key" : "look", fits: combo.length ? 60 : typed ? Math.max(meant(k) ? 55 : 0, fit(k.about, k.words)) : 0, text: k.about, side: k.keys, glyph: Theme.ic.set_keys ?? "",
            run: () => { if (k.run) Quickshell.execDetached(["hyprctl", "eval", "PRESS(" + Run.lua(k.about) + ")"]); else Settings.show("Keybinds") } }))
    }
    function copied(): var {
        const words = typed.toLowerCase().split(/\s+/)
        return clips.filter(c => words.every(w => c.text.toLowerCase().includes(w))).map(c => ({
            key: "clip " + c.id, type: "clip", text: c.text.replace(/\s+/g, " "), side: c.side ?? "", picture: root.kind === "clips" ? c.picture ?? "" : "", glyph: root.kind === "clips" && c.picture ? "" : Theme.ic.clipboard ?? "",
            run: () => Run.script("clip", "copy", c.id), remove: () => { clips = clips.filter(o => o.id !== c.id); Run.job(["clip", "delete", c.id], "", null) } }))
    }
    function files(): var {
        return found.files.map(f => ({ key: "file " + f.path, type: "file", fits: fit(f.name, "") * (/\/\./.test(f.path) || !/^(~|\/(run\/media|mnt|media)\/)/.test(f.where) && typed[0] !== "/" ? 0.5 : 1),   // your own files count more
                                         text: f.name, side: f.where, glyph: sign(f), run: () => Run.script("open", f.path), folder: () => Run.script("open", f.path.replace(/\/[^\/]*$/, "") || "/"), path: f.path }))
    }
    function timers(): var {
        if (!/^timers?\b/i.test(typed)) return []
        const row = (text, side, key, run) => ({ key: "timer " + key, type: "timer", fits: 70, text, side, glyph: Theme.ic.timer ?? "", run })
        const t = Countdown.read(typed)
        if (t) return [row(t.name ? "Timer: " + t.name : "Timer", (t.clock ? "in " : "") + Countdown.length(t.ms) + ", until " + Theme.time(new Date(t.end || Date.now() + t.ms)), "new", () => Countdown.start(Countdown.read("timer " + (t.clock ? Theme.time(new Date(t.end)) + " " + t.name : t.ms / 1000 + "s " + t.name)) ?? t))]
        if (!/^timers?$/i.test(typed)) return []
        return [...Countdown.list.map(t => row("Stop " + (t.name || "timer"), "until " + Theme.time(new Date(t.end)), t.id, () => Countdown.stop(t.id))),
                ...[5, 10, 25].map(n => row("Timer " + n + " min", "until " + Theme.time(new Date(Date.now() + n * 60000)), "quick" + n, () => Countdown.start({ ms: n * 60000, end: 0, name: "", clock: false })))]
    }
    function phone(): var {      // only while one is plugged in
        if (!Phone.phone || typed.length < 2) return []
        return pick(Phone.actions, a => a.name, a => "phone android " + a.words, a => 0).map(a => ({ key: "phone " + a.what, type: "phone", fits: fit(a.name, "phone android " + a.words), text: (Phone.isOn(a.what) ? "Stop: " : "") + a.name, side: "", glyph: Theme.ic.phone ?? "", run: () => Phone.act(a.what) }))
    }
    readonly property var rows: {
        if (faces) return []
        if (kind === "apps") return programs()
        if (kind === "files") return files()
        if (kind === "settings") return options()
        if (kind === "keys") return shortcuts()
        if (kind === "clips") return copied()
        if (kind === "scratch") return windows(true)
        const out = [], add = (head, list) => { if (list.length) out.push({ head: head, key: "" }, ...list) }
        out.push(...timers())
        if (found.sum && !pending) out.push({ key: "sum", type: "sum", text: "= " + found.sum.text, side: "", glyph: Theme.ic.calc ?? "", run: () => Run.script("clip", "text", found.sum.value) })
        if (!typed) {
            add("Apps", programs().slice(0, 4)); add("Scratchpad", windows(true).slice(0, 4)); add("Clipboard", copied().slice(0, 3))
            return out
        }
        // the kind with the best result comes first, otherwise in this order
        const kinds = [["Phone", phone(), 4], ["Apps", programs(), 5], ["Scratchpad", windows(true), 4], ["Open windows", windows(false), 4], ["Shortcuts", shortcuts(), 4], ["Settings", options(), 4], ["Files", typed.length > 1 ? files() : [], 6], ["Clipboard", copied(), 4]]
            .map(([head, list, most], i) => ({ head, nth: i, list: list.slice(0, most), points: head === "Clipboard" || !list.length ? 0 : list[0].fits - i * 2 }))
        kinds.sort((a, b) => b.points - a.points || a.nth - b.nth)
        for (const k of kinds) add(k.head, k.list)
        return out
    }
    readonly property var row: rows[list.currentIndex]

    // --- choosing. New answers must not move the choice to something else
    function settle(): void {
        let i = moved ? rows.findIndex(r => r.key === at) : -1
        if (i < 0) { moved = false; i = rows.findIndex(r => !r.head) }
        list.currentIndex = i
        if (i >= 0) at = rows[i].key
        if (i <= 1) list.positionViewAtBeginning()
    }
    function choose(i: int): void { if (rows[i] && !rows[i].head) { list.currentIndex = i; at = rows[i].key; moved = true } }
    function step(by: int): void {
        for (let i = list.currentIndex, n = 0; n < rows.length; n++) {
            i = (i + by + rows.length) % rows.length
            if (!rows[i].head) { choose(i); if (i === 1 && rows[0].head) list.positionViewAtBeginning(); return }
        }
    }
    function page(by: int): void { let i = Math.max(0, Math.min(rows.length - 1, list.currentIndex + by * 8)); while (rows[i]?.head) i += i + by < 0 ? 1 : by; choose(i) }

    property var waiting: null         // runs once the window is gone, or it would take the focus back from what just opened
    onBackingWindowVisibleChanged: if (!backingWindowVisible && waiting) { const run = waiting; waiting = null; Qt.callLater(run) }
    function later(run: var): void { waiting = run; hideNow() }
    function copyEmoji(): void { const text = emoji.take(); if (text) later(() => Run.script("clip", "text", text)) }
    function accept(folder: bool): void {
        if (faces) return copyEmoji()
        // typed faster than it calculates or finds files: a program is there at once, the rest is worth the moment
        if (pending && !moved && !(["app", "setting", "key", "timer"].includes(row?.type) && row.fits >= 45)) { eager = true; return }
        if (!row || row.head) return
        later(folder && row.folder ? row.folder : row.run)
    }

    Column {
        width: parent.width
        spacing: 12
        Rectangle {
            width: parent.width; height: 42
            color: Theme.thin ? Theme.alpha(Theme.overlay, 0.35) : Theme.bgAlt; radius: Theme.radiusSmall
            Label { id: prompt; x: 12; height: parent.height; text: Theme.ic.search ?? ""; color: Theme.accent }
            TextInput {
                id: field
                anchors { left: prompt.right; right: parent.right; leftMargin: 12; rightMargin: 12 }
                height: parent.height; verticalAlignment: TextInput.AlignVCenter
                color: Theme.fg; selectionColor: Theme.accent; selectedTextColor: Theme.onAccent
                font { family: Theme.font; pixelSize: Theme.fontPx + 1 } clip: true; focus: true; maximumLength: 300
                Keys.onPressed: event => {
                    const ctrl = event.modifiers & Qt.ControlModifier, row = root.row
                    if (Hints.key(event)) return
                    if (root.faces && emoji.key(event)) { event.accepted = true; return }
                    switch (event.key) {
                    case Qt.Key_Escape: root.hide(); break
                    case Qt.Key_Return: case Qt.Key_Enter: root.accept(!!ctrl); break
                    case Qt.Key_Down: root.step(1); break
                    case Qt.Key_Up: root.step(-1); break
                    case Qt.Key_Tab: root.turn(1); break
                    case Qt.Key_Backtab: root.turn(-1); break
                    case Qt.Key_PageDown: root.page(1); break
                    case Qt.Key_PageUp: root.page(-1); break
                    case Qt.Key_Delete: if (!row?.remove || cursorPosition < text.length) return; row.remove(); break
                    case Qt.Key_C: if (ctrl && row?.path && !selectedText) { const path = row.path; root.later(() => Run.script("clip", "text", path)); break } return
                    case Qt.Key_N: if (ctrl) { root.step(1); break } return
                    case Qt.Key_P: if (ctrl) { root.step(-1); break } return
                    default: return
                    }
                    event.accepted = true
                }
                Label { visible: field.text === ""; text: "Search"; color: Theme.muted; height: parent.height }
            }
        }
        Choices { options: root.kinds; value: root.kind; onChosen: v => { root.kind = v; field.forceActiveFocus() } }
        EmojiGrid { id: emoji; width: parent.width; visible: root.faces; active: root.open && root.faces; query: root.typed.replace(/^:|:$/g, "").trim(); onPicked: root.copyEmoji() }
        ListView {
            id: list
            width: parent.width; height: Math.min(contentHeight, 440)
            visible: count > 0; clip: true; spacing: 2
            model: root.rows
            onModelChanged: root.settle()   // the list goes back to its first line by itself, after rowsChanged
            boundsBehavior: Flickable.StopAtBounds; highlightMoveDuration: 0
            delegate: MenuRow { width: list.width; onChosenBy: root.choose(index); onClicked: { root.choose(index); root.accept(false) } }
        }
        Label {
            visible: root.rows.length === 0 && !root.faces; leftPadding: 12; height: 30; color: Theme.fgDim
            text: root.pending ? "…" : root.typed ? "No results" : root.kind === "scratch" ? "No hidden windows" : root.kind === "clips" ? "Clipboard is empty" : ""
        }
    }
}
