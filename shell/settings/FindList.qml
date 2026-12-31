import QtQuick
import qs.common

// a long list with a search field. items: [{ value, text, note, more }], more: only for the search
Column {
    id: root
    property var items: []
    property var now
    property int most: 200         // so many are shown
    property var extra: typed => []    // more choices, made from what was typed. They come last
    property string hint: "Search…"
    property string typed: ""
    readonly property var words: typed.toLowerCase().split(/\s+/).filter(w => w)
    readonly property var list: items.filter(i => words.every(w => (i.text + " " + (i.note ?? "") + " " + (i.more ?? "")).toLowerCase().includes(w)))
        // the ones with exactly that word go first: .c before .css
        .map((i, n) => ({ i, n, exact: words.length === 1 && (i.note ?? "").toLowerCase().split(" ").some(e => e === words[0] || e === "." + words[0]) }))
        .sort((a, b) => b.exact - a.exact || a.n - b.n).map(x => x.i).slice(0, most).concat(extra(typed.trim()))
    signal chosen(var value)
    width: parent?.width ?? 0
    spacing: 8
    function grab() { find.grab() }
    Component.onCompleted: Qt.callLater(() => { if (typeof find?.grab === "function") { find.grab(); Settings.unfolded(root) } })      // it may be closed again by then
    Field { id: find; width: 300; hint: root.hint; onEdited: t => root.typed = t; onAccepted: if (root.list.length) root.chosen(root.list[0].value) }
    ListView {
        width: parent.width; height: Math.min(contentHeight, 240); clip: true; boundsBehavior: Flickable.StopAtBounds
        model: root.list
        delegate: Rectangle {
            id: row
            required property var modelData
            readonly property bool on: root.now !== undefined && modelData.value === root.now
            width: ListView.view.width; height: 30; color: on ? Theme.accent : area.containsMouse ? Theme.hover : "transparent"
            Label { x: 10; width: parent.width - note.width - 30; height: parent.height; text: row.modelData.text; elide: Text.ElideRight; color: row.on ? Theme.onAccent : Theme.fg; textFormat: Text.PlainText }
            Label { id: note; anchors { right: parent.right; rightMargin: 10 } height: parent.height; text: row.modelData.note ?? ""; color: row.on ? Theme.onAccent : Theme.fgDim }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { const list = root, v = row.modelData.value; list.chosen(v) } }
        }
    }
    Label { visible: root.list.length === 0; height: 30; text: root.items.length ? "No results" : "…"; color: Theme.muted }
}
