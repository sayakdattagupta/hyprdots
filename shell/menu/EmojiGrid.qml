import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// emoji and characters in rows, under their groups. The list comes from bin/emoji-list
Column {
    id: root
    property bool active: false        // the list is read when it is needed for the first time
    property string query: ""
    property var groups: []            // [name, [[emoji, name, words, [the five skin tones]]]]
    property var used: ({})            // how often, and when last
    property int tone: 0
    property int line: 0               // the chosen one
    property int col: 0
    readonly property int columns: Math.floor(width / 50)
    readonly property var current: rows[line]?.cells?.[col] ?? null
    signal picked()
    spacing: 8

    onActiveChanged: if (active && !list.path) list.path = Qt.resolvedUrl("emoji.json").toString().replace(/^file:\/\//, "")
    FileView { id: list; printErrors: false; onLoaded: root.groups = JSON.parse(text()) }
    FileView {
        id: file
        path: Quickshell.statePath("emoji.json")
        blockLoading: true; printErrors: false
        onLoaded: { try { const j = JSON.parse(text()); root.used = j.used ?? {}; root.tone = j.tone ?? 0 } catch (e) {} }
    }
    function save(): void { file.setText(JSON.stringify({ used, tone })) }
    function look(e: var): string { return tone > 0 && e?.[3] ? e[3][tone - 1] : e?.[0] ?? "" }
    function take(): string {          // the chosen one, and remember it
        if (!current) return ""
        const text = look(current), key = current[0]
        used = Object.assign({}, used, { [key]: [(used[key]?.[0] ?? 0) + 1, Date.now()] }); save()
        return text
    }
    function setTone(t: int): void { tone = t; save() }

    // ":)" and the like, as they have always been typed
    readonly property var typedFaces: ({ ")": "🙂", "(": "🙁", "d": "😃", "p": "😛", "o": "😮", "/": "😕", "|": "😐", "'(": "😢", "*": "😘" })
    // what people use most, so these come first among the ones that fit
    readonly property var common: "😂 ❤️ 🤣 👍 😭 🙏 😘 🥰 😍 😊 🎉 😁 💕 🥺 😅 🔥 🤦 🤷 🙄 😆 🤗 😉 🎂 🤔 👏 🙂 😳 🥳 😎 👌 💜 😔 💪 ✨ 💖 👀 😋 😏 😢 💗 😩 💯 🌹 🎈 💙 😃 😡 😜 🙈 🤞 😄 🙌 🤪 😀 💀 💔 😌 🤩 🙃 😬 😱 😴 🤭 😐 😒 😇 🌸 😈 🎶 ✌️ 😞 💚 ☀️ 🖤 💰 👑 🎁 💥 🙋 ☹️ 💩 ✅ 🚀 👋".split(" ")
    function find(): var {
        const text = query.toLowerCase().trim(), words = text.split(/\s+/), out = []
        let n = 0
        for (const [, list] of groups) for (const e of list) {
            n++
            const name = e[1].toLowerCase().split(/[\s:,“”-]+/), more = e[2].split(" ")
            let points = e[0] === typedFaces[text] || e[0] === text ? 100 : 0
            if (!points) for (const w of words) {
                const p = name.includes(w) ? 10 : more.includes(w) ? 8 : name.some(x => x.startsWith(w)) ? 6 : more.some(x => x.startsWith(w)) ? 4 : 0
                if (!p) { points = 0; break }
                points += p
            }
            if (points) out.push({ e, n, points: points + (e[1].toLowerCase() === text ? 20 : 0) + (common.includes(e[0]) ? 5 - common.indexOf(e[0]) / 25 : 0) + Math.min(6, used[e[0]]?.[0] ?? 0) - name.length * 0.1 })
        }
        return out.sort((a, b) => b.points - a.points || a.n - b.n).slice(0, columns * 12).map(o => o.e)
    }
    readonly property var rows: {
        if (!active || !groups.length || columns < 1) return []
        const out = [], add = (head, cells) => { if (!cells.length) return; if (head) out.push({ head }); for (let i = 0; i < cells.length; i += columns) out.push({ cells: cells.slice(i, i + columns) }) }
        if (query) { add("", find()); return out }
        const often = Object.keys(used).sort((a, b) => used[b][0] - used[a][0] || used[b][1] - used[a][1]).slice(0, columns * 2), all = {}
        if (often.length) for (const [, list] of groups) for (const e of list) all[e[0]] = e
        add("Most used", often.map(k => all[k]).filter(e => e))
        for (const [name, list] of groups) add(name, list)
        return out
    }
    onRowsChanged: first()
    function first(): void { line = Math.max(0, rows.findIndex(r => r.cells)); col = 0; view.positionViewAtBeginning() }
    function choose(l: int, c: int): void { line = l; col = Math.max(0, Math.min((rows[l]?.cells?.length ?? 1) - 1, c)); if (l <= 1) view.positionViewAtBeginning(); else view.positionViewAtIndex(l, ListView.Contain) }
    function up(by: int): void { let l = line; for (let n = 0; n < rows.length; n++) { l = (l + by + rows.length) % rows.length; if (rows[l].cells) return choose(l, col) } }
    function key(event: var): bool {
        const ctrl = event.modifiers & Qt.ControlModifier
        if (event.key === Qt.Key_T && ctrl) { setTone((tone + 1) % 6); return true }
        if (!rows.length) return false
        if (event.key === Qt.Key_Left) { if (col > 0) choose(line, col - 1); else { up(-1); choose(line, columns) } }
        else if (event.key === Qt.Key_Right) { if (col < rows[line].cells.length - 1) choose(line, col + 1); else { up(1); choose(line, 0) } }
        else if (event.key === Qt.Key_Up) up(-1)
        else if (event.key === Qt.Key_Down) up(1)
        else if (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp) {      // to the next group
            const heads = rows.map((r, i) => r.head ? i : -1).filter(i => i >= 0)
            if (!heads.length) return true
            const now = heads.filter(i => i < line).length - 1, to = heads[(now + (event.key === Qt.Key_PageDown ? 1 : heads.length - 1)) % heads.length]
            choose(to + 1, 0); view.positionViewAtIndex(to, ListView.Beginning)
        }
        else return false
        return true
    }

    ListView {
        id: view
        width: parent.width; height: root.query ? Math.min(contentHeight, 400) : 400
        visible: root.rows.length > 0; clip: true; boundsBehavior: Flickable.StopAtBounds; highlightMoveDuration: 0
        model: root.rows
        delegate: Item {
            id: line
            required property var modelData
            required property int index
            width: view.width; height: modelData.head ? 28 : 48
            Label { visible: !!line.modelData.head; x: 12; height: parent.height; text: line.modelData.head ?? ""; color: Theme.muted; font.pixelSize: Theme.smallPx }
            Row {
                Repeater {
                    model: line.modelData.cells ?? []
                    Rectangle {
                        id: cell
                        required property var modelData
                        required property int index
                        readonly property bool on: root.line === line.index && root.col === index
                        width: view.width / root.columns; height: 48
                        color: on ? Theme.accent : "transparent"
                        Label { anchors.centerIn: parent; text: root.look(cell.modelData); color: cell.on ? Theme.onAccent : Theme.fg; font.pixelSize: 26 }
                        MouseArea {
                            anchors.fill: parent; hoverEnabled: true
                            property point was: Qt.point(-1, -1)      // only a pointer that really moves chooses
                            onPositionChanged: mouse => { const p = mapToGlobal(mouse.x, mouse.y); if (was.x >= 0 && (p.x !== was.x || p.y !== was.y)) { root.line = line.index; root.col = cell.index } was = p }
                            onClicked: { root.line = line.index; root.col = cell.index; root.picked() }
                        }
                    }
                }
            }
        }
    }
    Label { visible: root.rows.length === 0; leftPadding: 12; height: 30; color: Theme.fgDim; text: root.groups.length ? "No results" : "…" }
    Item {
        width: parent.width; height: 30
        Label { x: 12; width: parent.width - tones.width - 24; height: parent.height; text: root.current?.[1] ?? ""; elide: Text.ElideRight; color: Theme.fgDim }
        Choices { id: tones; anchors { right: parent.right; verticalCenter: parent.verticalCenter } options: ["✋", "✋🏻", "✋🏼", "✋🏽", "✋🏾", "✋🏿"].map((text, value) => ({ text, value })); value: root.tone; onChosen: t => root.setTone(t) }
    }
}
