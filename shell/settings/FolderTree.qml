import QtQuick
import Quickshell
import qs.common

// folders with a box in front of each: on, off, or only a part of it. A click on the name opens the folder
// source(path, done) gives the entries of a folder, boxOf(entry) says how its box looks, chosen(path, on) that it was clicked
Column {
    id: root
    property var source
    property var boxOf: e => e.state
    property bool hidden: false        // also those that begin with a dot
    signal chosen(string path, bool on)
    property var inside: ({})          // what is known, by folder
    property var unfolded: []
    property var whole: []             // long folders that are shown to the end
    readonly property int most: 40
    width: parent?.width ?? 0
    function load(path: string): void { source(path, list => { const all = Object.assign({}, inside); all[path] = list; inside = all }) }
    function reload(): void { load(""); for (const p of unfolded) load(p) }
    function reset(): void { unfolded = []; whole = []; inside = ({}); load("") }
    function fold(path: string): void { if (unfolded.includes(path)) unfolded = unfolded.filter(p => p !== path); else { unfolded = [...unfolded, path]; load(path) } }
    readonly property var rows: {
        const out = ({}), add = (path, depth) => {
            const list = (inside[path] ?? []).filter(e => hidden || !e.hidden), shown = whole.includes(path) ? list : list.slice(0, most)
            for (const e of shown) { out[e.path] = Object.assign({ depth: depth }, e); if (e.folder && unfolded.includes(e.path)) add(e.path, depth + 1) }
            if (list.length > shown.length) out["\n" + path] = { more: list.length - shown.length, of: path, depth: depth }
        }
        add("", 0)
        return out
    }
    Repeater {
        model: ScriptModel { values: Object.keys(root.rows) }
        Item {
            id: row
            required property string modelData
            readonly property var e: root.rows[modelData] ?? ({ depth: 0 })
            readonly property string mark: e.more ? "" : root.boxOf(e) ?? "off"
            width: root.width; height: 30
            Rectangle { anchors { fill: parent; leftMargin: -6; rightMargin: -6 } color: Theme.hover; visible: name.containsMouse || box.containsMouse }
            Rectangle {
                x: row.e.depth * 24; width: 16; height: 16; anchors.verticalCenter: parent.verticalCenter; visible: !row.e.more
                color: "transparent"; border { width: 1; color: row.mark === "locked" ? Theme.overlay : row.mark === "off" ? Theme.muted : Theme.accent }
                Rectangle { anchors.centerIn: parent; visible: row.mark === "on" || row.mark === "part"; width: 10; height: row.mark === "on" ? 10 : 2; color: Theme.accent }
            }
            Label {
                x: row.e.depth * 24 + 28; width: Math.min(implicitWidth, note.x - x - 12); height: parent.height; elide: Text.ElideMiddle; textFormat: Text.PlainText
                text: row.e.more ? "Show " + row.e.more + " more" : (row.e.name ?? "").replace(/\n/g, " ") + (row.e.folder ? "/" : ""); color: row.e.more || row.mark === "locked" ? Theme.muted : Theme.fg
            }
            Label { id: note; anchors { right: size.left; rightMargin: 16 } height: parent.height; font.pixelSize: Theme.smallPx; text: row.e.new ? "New" : row.e.note ?? ""; color: row.e.new ? Theme.accent : /^Not /.test(text) ? Theme.warn : Theme.fgDim }
            Label { id: size; anchors.right: parent.right; width: 70; horizontalAlignment: Text.AlignRight; height: parent.height; text: row.e.more ? "" : System.size(row.e.size ? Math.max(1000, row.e.size) : 0); color: Theme.fgDim }
            MouseArea { id: name; anchors { fill: parent; leftMargin: row.e.depth * 24 + 24 } hoverEnabled: true; enabled: !!row.e.more || !!row.e.folder && row.mark !== "locked"; cursorShape: Qt.PointingHandCursor
                        onClicked: if (row.e.more) root.whole = [...root.whole, row.e.of]; else root.fold(row.modelData) }
            MouseArea { id: box; x: row.e.depth * 24 - 4; width: 26; height: parent.height; hoverEnabled: true; enabled: !row.e.more && row.mark !== "locked"; cursorShape: Qt.PointingHandCursor; onClicked: root.chosen(row.modelData, row.mark !== "on") }
        }
    }
}
