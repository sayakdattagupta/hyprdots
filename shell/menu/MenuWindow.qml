import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.common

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

    // all letters in order, better when they are together or start a word
    function match(needle, hay) {
        let at = 0, points = 0, last = -2
        for (const c of needle) {
            const i = hay.indexOf(c, at)
            if (i < 0) return -1
            points += i === last + 1 ? 8 : 1
            if (i === 0 || " -_./".includes(hay[i - 1])) points += 6
            last = i; at = i + 1
        }
        return points - hay.length * 0.05 + (hay.startsWith(needle) ? 20 : hay.includes(needle) ? 10 : 0)
    }
    function filter(rows, typed) {
        const byUse = (a, b) => (b.score ?? 0) - (a.score ?? 0) || a.text.localeCompare(b.text)
        if (!typed) return rows.length && rows[0].score !== undefined ? [...rows].sort(byUse) : rows
        const needle = typed.toLowerCase(), found = []
        for (const row of rows) {
            let points = match(needle, row.text.toLowerCase())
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
        spacing: 13

        Rectangle {
            width: parent.width; height: 38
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
            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool chosen: ListView.isCurrentItem
                readonly property color ink: chosen ? Theme.onAccent : Theme.fg
                width: list.width; height: modelData.picture ? 76 : 38
                color: chosen ? Theme.accent : "transparent"
                radius: Theme.radiusSmall

                IconImage {
                    id: picture
                    readonly property string file: row.modelData.icon ? Quickshell.iconPath(row.modelData.icon, true) || Quickshell.iconPath("application-x-executable", true) : ""
                    visible: file !== ""
                    x: 12; anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 22
                    source: file
                }
                Image { id: photo; visible: !!row.modelData.picture; x: 12; anchors.verticalCenter: parent.verticalCenter; width: 104; height: 62; fillMode: Image.PreserveAspectFit; asynchronous: true; sourceSize: Qt.size(208, 124); source: visible ? "file://" + row.modelData.picture : "" }
                Label { id: glyph; visible: !!row.modelData.glyph; x: 12; height: parent.height; text: row.modelData.glyph ?? ""; color: row.ink }
                Label {
                    readonly property real start: photo.visible ? 130 : row.modelData.icon !== undefined || glyph.visible ? 46 : 12
                    x: start; height: parent.height
                    width: parent.width - start - 12 - (side.text ? side.implicitWidth + 12 : 0)
                    text: row.modelData.text; color: row.ink; elide: Text.ElideRight
                }
                Label { id: side; anchors { right: parent.right; rightMargin: 12 } height: parent.height; text: row.modelData.side ?? ""; color: row.chosen ? Theme.onAccent : Theme.fgDim }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    // only a pointer that really moves chooses, not one that happens to rest where the list opens
                    property point was: Qt.point(-1, -1)
                    onPositionChanged: mouse => {
                        const p = mapToGlobal(mouse.x, mouse.y)
                        if (was.x >= 0 && (p.x !== was.x || p.y !== was.y)) list.currentIndex = row.index
                        was = p
                    }
                    onClicked: root.accept(row.index)
                }
            }
        }
    }
}
