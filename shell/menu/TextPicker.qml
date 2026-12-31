import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.common

// text and QR codes on the screen or in a picture, to choose from before anything is copied.
// bin/shot opens it with a picture, bin/read-text says where the words are
PanelWindow {
    id: root
    property bool open: false
    property string file: ""
    property bool whole: false         // a picture of this screen, it lies exactly above it
    property bool aim: false           // go to the QR code as soon as it is found
    property var words: []             // { x, y, w, h, text, line, block } in the pixels of the picture, in reading order
    property var codes: []             // { x, y, w, h, text }
    property var picked: []            // the numbers of the chosen words, in order
    property int code: -1              // or the chosen code
    property int from: -1              // with the keyboard: where the choice began, and where it is now
    property int cursor: -1
    property bool busy: false
    property string error: ""
    property int asked: 0
    property var size: ({ width: 1, height: 1 })

    IpcHandler {
        target: "text"
        function open(file: string, what: string): string { root.present(file, what); return "ok" }
        function close(): string { if (!root.open) return ""; root.hide(); return "closed" }
    }
    function present(path: string, what: string): void {
        const m = Hyprland.focusedMonitor
        screen = Quickshell.screens.find(s => s.name === m?.name) ?? Quickshell.screens[0]
        clear(); words = []; codes = []; error = ""; busy = true; whole = what === "screen"; aim = what === "code"
        file = path; open = true; keys.forceActiveFocus()
        const n = ++asked
        Run.job(["read-text", "words", path], "", (ok, text) => {
            if (n !== asked || !open) return
            busy = false
            if (!ok) { error = text.trim(); return }
            try { const found = JSON.parse(text); size = found; words = found.words; codes = found.codes } catch (e) { error = "That did not work" }
            if (aim && codes.length) code = 0
        })
    }
    function hide(): void { if (!open) return; open = false; asked++; clear(); file = ""; words = []; codes = []; if (whole) Run.job(["shot", "forget"], "", null) }
    function clear(): void { picked = []; code = -1; from = cursor = -1; band = Qt.rect(0, 0, 0, 0) }

    // --- choosing
    property rect band: Qt.rect(0, 0, 0, 0)        // what is being dragged, in the pixels of the picture
    readonly property real k: picture.width / size.width
    function hits(o: var, x: real, y: real): bool { return x >= o.x - 3 && y >= o.y - 3 && x <= o.x + o.w + 3 && y <= o.y + o.h + 3 }
    function within(b: rect): var { const out = []; words.forEach((w, i) => { const x = w.x + w.w / 2, y = w.y + w.h / 2; if (x >= b.x && x <= b.x + b.width && y >= b.y && y <= b.y + b.height) out.push(i) }); return out }
    // read once more, only this area: it has one background, so more of it is found
    function sharpen(b: rect): void {
        const x = Math.max(0, Math.round(b.x)), y = Math.max(0, Math.round(b.y)), w = Math.round(b.width), h = Math.round(b.height)
        if (w < 12 || h < 8) return
        const n = ++asked
        busy = true
        Run.job(["read-text", "words", file, x + "," + y + " " + w + "x" + h], "", (ok, text) => {
            if (n !== asked || !open) return
            busy = false
            let found = []
            if (ok) try { found = JSON.parse(text).words } catch (e) {}
            const old = within(b), letters = list => list.reduce((all, w) => all + w.text.length, 0)
            if (!found.length || letters(found) < letters(old.map(i => words[i]))) return
            const at = old.length ? old[0] : words.length, gone = new Set(old), base = 1000 * n
            const before = words.filter((w, i) => i < at && !gone.has(i)), after = words.filter((w, i) => i >= at && !gone.has(i))
            words = [...before, ...found.map(w => Object.assign({}, w, { line: base + w.line, block: base + w.block, part: base + w.part })), ...after]
            picked = found.map((w, i) => before.length + i)
            from = before.length; cursor = before.length + found.length - 1
        })
    }
    readonly property var marks: { const m = {}; for (const i of picked) m[i] = true; return m }
    function wordAt(x: real, y: real): int { return words.findIndex(o => hits(o, x, y)) }
    function nearest(x: real, y: real): int {      // while dragging, the pointer may be between two
        let best = -1, least = Infinity
        words.forEach((o, i) => { const d = Math.max(0, o.x - x, x - o.x - o.w) + 3 * Math.max(0, o.y - y, y - o.y - o.h); if (d < least) { least = d; best = i } })
        return best
    }
    function press(x: real, y: real, more: bool): void {       // a click: a word more or less. With shift everything up to it
        const c = codes.findIndex(o => hits(o, x, y)), w = wordAt(x, y)
        if (c >= 0 || w < 0) { clear(); code = c; return }
        code = -1
        if (more && from >= 0) { cursor = w; picked = range(from, w); return }
        picked = marks[w] ? picked.filter(i => i !== w) : [...picked, w].sort((a, b) => a - b)
        from = cursor = w
    }
    // which edges of the box are here: [-1 left or 1 right, -1 top or 1 bottom], and 0 for none
    function edges(x: real, y: real): var {
        const b = band, r = 7 / k
        if (!b.width || x < b.x - r || y < b.y - r || x > b.x + b.width + r || y > b.y + b.height + r) return [0, 0]
        return [Math.abs(x - b.x) <= r ? -1 : Math.abs(x - b.x - b.width) <= r ? 1 : 0, Math.abs(y - b.y) <= r ? -1 : Math.abs(y - b.y - b.height) <= r ? 1 : 0]
    }
    function box(ax: real, ay: real, bx: real, by: real): void {
        const x = Math.max(0, Math.min(ax, bx)), y = Math.max(0, Math.min(ay, by))
        band = Qt.rect(x, y, Math.max(1, Math.min(size.width, Math.max(ax, bx)) - x), Math.max(1, Math.min(size.height, Math.max(ay, by)) - y))
        picked = within(band)
    }
    readonly property var wide: { const m = {}; for (const w of words) { const o = m[w.part]; m[w.part] = o ? [Math.min(o[0], w.x), Math.max(o[1], w.x + w.w)] : [w.x, w.x + w.w] } return m }      // from where to where each part goes
    // everything between two words. In the same part only what is in it, otherwise not what lies completely beside both
    function range(a: int, b: int): var {
        const out = [], part = words[a]?.part, same = part === words[b]?.part, p = wide[part] ?? [0, 0], q = wide[words[b]?.part] ?? p, l = Math.min(p[0], q[0]), r = Math.max(p[1], q[1])
        for (let i = Math.min(a, b); i <= Math.max(a, b); i++) if (words[i] && (same ? words[i].part === part : wide[words[i].part][1] > l && wide[words[i].part][0] < r)) out.push(i)
        return out
    }
    function walk(dx: int, dy: int, more: bool): void {
        if (!words.length) return
        code = -1
        let to = cursor
        if (to < 0) to = 0
        else if (dx) to = Math.max(0, Math.min(words.length - 1, to + dx))
        else {
            const w = words[to], cx = w.x + w.w / 2, cy = w.y + w.h / 2
            let least = Infinity
            words.forEach((o, i) => {
                const y = (o.y + o.h / 2 - cy) * dy, x = Math.max(0, o.x - cx, cx - o.x - o.w)
                if (y > Math.max(o.h, w.h) * 0.6 && y * 2 + x < least) { least = y * 2 + x; to = i }
            })
        }
        cursor = to
        if (!more || from < 0) from = to
        picked = range(from, cursor)
    }
    readonly property bool wifi: code >= 0 && /^WIFI:/.test(codes[code].text)
    readonly property string link: code >= 0 && /^https?:\/\/\S+$/.test(codes[code].text) ? codes[code].text : picked.length === 1 && /^https?:\/\/\S+$/.test(words[picked[0]]?.text ?? "") ? words[picked[0]].text : ""
    readonly property string said: {
        if (code >= 0) return wifi ? "Wi-Fi: " + (codes[code].text.match(/S:((?:\\.|[^;\\])*)/)?.[1] ?? "").replace(/\\(.)/g, "$1") : codes[code].text
        if (exact !== "") return exact
        let out = "", last = null
        for (const i of picked) { const w = words[i]; if (!w) continue; out += last === null ? "" : w.line === last ? " " : "\n"; out += w.text; last = w.line }
        return out
    }
    // exactly what would be copied, a moment later
    property string exact: ""
    onPickedChanged: { exact = ""; if (picked.length) laying.restart(); else laying.stop() }
    Timer {
        id: laying
        interval: 80
        onTriggered: { const now = root.picked; Run.job(["read-text", "join"], JSON.stringify(now.map(i => root.words[i]).filter(w => w)), (ok, text) => { if (ok && now === root.picked) root.exact = text.replace(/\n$/, "") }) }
    }
    function copy(): void {
        if (code < 0 && !words.length) return
        const what = code >= 0 ? ["code", codes[code].text] : ["words", JSON.stringify((picked.length ? picked.map(i => words[i]) : words))]
        hide()
        Run.job(["shot", "take", what[0]], what[1], (ok, text) => {})
    }

    visible: open
    color: whole ? "transparent" : Theme.alpha("#000000", 0.92)
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "hyprdots-text"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Item {
        id: keys
        anchors.fill: parent; focus: true
        Keys.onPressed: event => {
            if (Hints.key(event)) return
            const more = event.modifiers & Qt.ShiftModifier, ctrl = event.modifiers & Qt.ControlModifier
            switch (event.key) {
            case Qt.Key_Escape: if (root.picked.length || root.code >= 0) root.clear(); else root.hide(); break
            case Qt.Key_Return: case Qt.Key_Enter: if (!event.isAutoRepeat) root.copy(); break
            case Qt.Key_C: if (ctrl) root.copy(); break
            case Qt.Key_A: root.code = -1; root.picked = root.words.map((w, i) => i); root.from = 0; root.cursor = root.words.length - 1; break
            case Qt.Key_Left: root.walk(-1, 0, more); break
            case Qt.Key_Right: root.walk(1, 0, more); break
            case Qt.Key_Up: root.walk(0, -1, more); break
            case Qt.Key_Down: root.walk(0, 1, more); break
            case Qt.Key_Tab: if (root.codes.length) { const next = (root.code + 1) % root.codes.length; root.clear(); root.code = next } break
            case Qt.Key_O: if (root.link) { const to = root.link; root.hide(); Run.command(["xdg-open", to], "") } break
            default: return
            }
            event.accepted = true
        }
        Image {
            id: picture
            readonly property real dpr: Hyprland.focusedMonitor?.scale ?? 1
            readonly property real fit: Math.min((parent.width - 80) / Math.max(1, implicitWidth), (parent.height - 260) / Math.max(1, implicitHeight))
            readonly property real by: root.whole ? 1 : Math.min(fit, Math.max(1 / dpr, 560 / Math.max(1, implicitWidth)))      // as large as it was, small ones larger
            width: root.whole ? parent.width : implicitWidth * by; height: root.whole ? parent.height : implicitHeight * by
            x: Math.round((parent.width - width) / 2); y: root.whole ? 0 : Math.round((parent.height - 180 - height) / 2)
            source: root.open && root.file ? "file://" + root.file : ""; cache: false; smooth: true
            Rectangle { anchors.fill: parent; color: "#000000"; opacity: root.whole ? 0.28 : 0.12 }
            Repeater {
                model: root.words
                Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool on: root.marks[index] === true
                    x: (modelData.x - 2) * root.k; y: (modelData.y - 3) * root.k; width: (modelData.w + 4) * root.k; height: (modelData.h + 6) * root.k
                    color: Theme.alpha(Theme.accent, on ? 0.42 : area.over === index ? 0.26 : 0.1)
                    border { width: 1; color: Theme.alpha(Theme.accent, on ? 1 : 0.4) }
                }
            }
            Repeater {
                model: root.codes
                Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool on: root.code === index
                    x: (modelData.x - 6) * root.k; y: (modelData.y - 6) * root.k; width: (modelData.w + 12) * root.k; height: (modelData.h + 12) * root.k
                    color: on ? Theme.alpha(Theme.accent, 0.25) : "transparent"; border { width: 2; color: Theme.accent }
                    Rectangle { anchors { bottom: parent.top; left: parent.left } width: tag.implicitWidth + 12; height: 24; color: Theme.accent
                                Label { id: tag; anchors.centerIn: parent; text: "QR code"; color: Theme.onAccent; font.pixelSize: Theme.smallPx } }
                }
            }
            Rectangle { visible: root.band.width > 0; x: root.band.x * root.k; y: root.band.y * root.k; width: root.band.width * root.k; height: root.band.height * root.k; color: "transparent"; border { width: 2; color: Theme.accent }
                Repeater {     // to pull at
                    model: area.dragging ? [] : [[0, 0], [0.5, 0], [1, 0], [0, 0.5], [1, 0.5], [0, 1], [0.5, 1], [1, 1]]
                    Rectangle { required property var modelData; x: modelData[0] * parent.width - 4; y: modelData[1] * parent.height - 4; width: 8; height: 8; color: Theme.accent }
                }
            }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton; hoverEnabled: true
            property point start
            property string mode: ""           // while the button is down: words, box or edge
            property bool dragging: false
            property int over: -1              // the word under the pointer
            property var side: [0, 0]
            property var was: null             // the box before its edge was moved
            cursorShape: side[0] && side[1] ? (side[0] === side[1] ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor) : side[0] ? Qt.SizeHorCursor : side[1] ? Qt.SizeVerCursor : over >= 0 ? Qt.IBeamCursor : Qt.CrossCursor
            function at(mouse: var): point { return Qt.point((mouse.x - picture.x) / root.k, (mouse.y - picture.y) / root.k) }
            onPressed: mouse => {
                if (mouse.button === Qt.RightButton) return root.hide()
                start = at(mouse); dragging = false; side = root.edges(start.x, start.y); was = root.band
                // on a word: from word to word. Beside them, or with ctrl: the box
                mode = side[0] || side[1] ? "edge" : root.wordAt(start.x, start.y) >= 0 && !(mouse.modifiers & Qt.ControlModifier) ? "words" : "box"
            }
            onPositionChanged: mouse => {
                const p = at(mouse)
                if (!(mouse.buttons & Qt.LeftButton)) { side = root.edges(p.x, p.y); over = side[0] || side[1] ? -1 : root.wordAt(p.x, p.y); return }
                if (!dragging && Math.abs(p.x - start.x) + Math.abs(p.y - start.y) < 8) return
                if (!dragging) { dragging = true; over = -1; root.code = -1; if (mode === "words") { root.band = Qt.rect(0, 0, 0, 0); root.from = root.wordAt(start.x, start.y) } else root.from = root.cursor = -1 }
                if (mode === "words") { const to = root.nearest(p.x, p.y); if (to !== root.cursor || !root.picked.length) { root.cursor = to; root.picked = root.range(root.from, to) } }
                else if (mode === "box") root.box(start.x, start.y, p.x, p.y)
                else root.box(side[0] < 0 ? p.x : was.x, side[1] < 0 ? p.y : was.y, side[0] > 0 ? p.x : was.x + was.width, side[1] > 0 ? p.y : was.y + was.height)
            }
            onReleased: mouse => {
                if (mouse.button !== Qt.LeftButton || !root.open) return
                const dragged = dragging
                dragging = false
                if (!dragged) { if (mode !== "edge") root.press(start.x, start.y, (mouse.modifiers & Qt.ShiftModifier) !== 0); return }
                if (mode === "words") return
                const b = root.band, c = root.codes.findIndex(o => o.x >= b.x - 8 && o.y >= b.y - 8 && o.x + o.w <= b.x + b.width + 8 && o.y + o.h <= b.y + b.height + 8)
                if (c >= 0 && root.picked.length < 3) { root.clear(); root.code = c; return }       // around a code means the code
                root.sharpen(b)
            }
        }
        // --- what would be copied. Above, when the choice is down there
        Rectangle {
            id: strip
            readonly property real low: root.code >= 0 ? (root.codes[root.code].y + root.codes[root.code].h) * root.k : root.picked.length ? Math.max(...root.picked.map(i => root.words[i] ? root.words[i].y + root.words[i].h : 0)) * root.k : 0
            readonly property bool up: root.whole && low > parent.height - height - 60
            width: Math.min(760, parent.width - 40); height: inside.height + 28
            anchors.horizontalCenter: parent.horizontalCenter; y: up ? 48 : parent.height - height - 32
            color: Theme.bg; border { width: 1; color: Theme.lineColor }
            MouseArea { property bool nokeys: true; anchors.fill: parent; acceptedButtons: Qt.AllButtons }
            Column {
                id: inside
                x: 14; y: 14; width: parent.width - 28; spacing: 8
                Label {
                    width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 6; elide: Text.ElideRight
                    color: root.error ? Theme.urgent : root.said ? Theme.fg : Theme.fgDim
                    text: root.said || root.error || (root.busy ? "Reading…" : root.words.length || root.codes.length ? [root.words.length ? root.words.length + (root.words.length === 1 ? " word" : " words") : "", root.codes.length ? root.codes.length + (root.codes.length === 1 ? " QR code" : " QR codes") : ""].filter(t => t).join(", ") : "No text found")
                }
                Row {
                    spacing: 8
                    Button { filled: true; enabled: root.words.length > 0 || root.code >= 0; color: Theme.accent; ink: Theme.onAccent; text: root.wifi ? "Copy password" : root.picked.length || root.code >= 0 ? "Copy" : "Copy all"; onClicked: root.copy() }
                    Button { visible: root.link !== ""; filled: true; text: "Open"; onClicked: { const to = root.link; root.hide(); Run.command(["xdg-open", to], "") } }
                    Button { visible: root.picked.length > 0 || root.code >= 0; filled: true; text: "Clear"; onClicked: root.clear() }
                    Button { filled: true; text: "Close"; onClicked: root.hide() }
                }
                KeyHelp { strip: true; width: parent.width; keys: [[["←", "→"], "Choose words"], [["Shift", "→"], "More words"], [["Ctrl", "Drag"], "Box anywhere"], [["A"], "All"], ...(root.codes.length ? [[["Tab"], "QR code"]] : []), ...(root.link ? [[["O"], "Open"]] : []), [["Enter"], "Copy"]] }
            }
        }
    }
}
