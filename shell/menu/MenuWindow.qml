import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import "match.js" as Match

// a list to pick from. present({ name, prompt, rows() }) with these for each row:
//   text, more (also searched), side (shown on the right), icon, glyph or picture (a file), score, stay (do not close), run(), remove() for the Delete key
Overlay {
    id: root
    property string name: ""
    property var spec: ({})
    readonly property var all: spec.rows ? spec.rows() : []   // follows changes, the program list may still be loading
    readonly property var shown: filter(all, field.text.trim())
    WlrLayershell.namespace: "hyprdots-menu"
    boxWidth: spec.width ?? 512
    help: spec.help ?? []

    function present(what) {
        name = what.name
        spec = what
        field.text = ""
        if (!open) show()
        choose(what.start ?? 0)
        list.positionViewAtIndex(list.currentIndex, ListView.Contain)
        field.forceActiveFocus()
    }
    // what was picked runs once the window is gone, or it would take the focus back from what just opened
    property var waiting: null
    onBackingWindowVisibleChanged: {
        if (backingWindowVisible || !waiting) return
        const run = waiting
        waiting = null
        Qt.callLater(run)
    }
    function choose(i) { list.currentIndex = shown.length ? Math.max(0, Math.min(shown.length - 1, i)) : -1 }
    function step(by) { if (shown.length) list.currentIndex = (list.currentIndex + by + shown.length) % shown.length }
    function accept(i) {
        const row = shown[i]
        if (!row) return
        if (row.stay) return row.run()
        waiting = row.run
        hideNow()
    }

    function filter(rows, typed) {
        const byUse = (a, b) => (b.score ?? 0) - (a.score ?? 0) || a.text.localeCompare(b.text)
        if (!typed) return rows.length && rows[0].score !== undefined ? [...rows].sort(byUse) : rows
        const needle = typed.toLowerCase(), found = []
        for (const row of rows) {
            let points = Match.match(needle, row.text.toLowerCase())
            if (points < 0 && row.more?.toLowerCase().includes(needle)) points = 0
            if (points >= 0) found.push({ row, points: points + Math.min(10, row.score ?? 0) })
        }
        found.sort((a, b) => b.points - a.points)
        const out = found.map(f => f.row)
        if (spec.other) out.push(spec.other(typed))
        return out
    }

    Column {
        width: parent.width
        spacing: 12

        Rectangle {
            width: parent.width; height: 42
            color: Theme.thin ? Theme.alpha(Theme.overlay, 0.35) : Theme.bgAlt
            radius: Theme.radiusSmall
            Label {
                id: prompt
                x: 12; height: parent.height
                text: root.spec.prompt ?? ""
                color: Theme.accent
            }
            TextInput {
                id: field
                anchors { left: prompt.right; right: parent.right; leftMargin: 12; rightMargin: 12 }
                height: parent.height
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.fg; selectionColor: Theme.accent; selectedTextColor: Theme.onAccent
                font.family: Theme.font; font.pixelSize: Theme.fontPx
                clip: true
                focus: true
                onTextEdited: root.choose(0)
                Keys.onPressed: event => {
                    const ctrl = event.modifiers & Qt.ControlModifier
                    if (root.help.length && Hints.key(event)) return
                    switch (event.key) {
                    case Qt.Key_Escape: root.hide(); break
                    case Qt.Key_Return: case Qt.Key_Enter: root.accept(list.currentIndex); break
                    case Qt.Key_Down: case Qt.Key_Tab: root.step(1); break
                    case Qt.Key_Up: case Qt.Key_Backtab: root.step(-1); break
                    case Qt.Key_PageDown: root.choose(list.currentIndex + 8); break
                    case Qt.Key_PageUp: root.choose(list.currentIndex - 8); break
                    case Qt.Key_Delete: { const row = root.shown[list.currentIndex], at = list.currentIndex; if (!row?.remove) return; row.remove(); root.choose(at); break }
                    case Qt.Key_G: if (ctrl) { root.hide(); break } return
                    case Qt.Key_N: if (ctrl) { root.step(1); break } return
                    case Qt.Key_P: if (ctrl) { root.step(-1); break } return
                    default: return
                    }
                    event.accepted = true
                }
                Label { visible: field.text === "" && !!root.spec.search; text: root.spec.search ?? ""; color: Theme.muted; height: parent.height }
            }
        }
        ListView {
            id: list
            width: parent.width
            height: Math.min(contentHeight, 8 * 42 - 4)
            visible: count > 0
            clip: true
            spacing: 4
            model: root.shown
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0
            delegate: MenuRow { width: list.width; onChosenBy: list.currentIndex = index; onClicked: root.accept(index) }
        }
    }
}
