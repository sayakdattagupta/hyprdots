import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.common

// a history that can be searched, sorted out and deleted. Used for notifications and for the clipboard
// items, newest first: { key, time, before, title, body, kind, source, icon, file, copy, link }
Column {
    id: root
    property var items: []
    property string noun: "entries"
    property string hint
    property string empty: "Nothing yet"
    property var details: ({})         // more about one, once it is unfolded: { text } or { picture }
    property bool rich: false          // the text may hold bold and links
    property bool sources: false       // can be grouped by where they come from
    property bool bySource: false
    signal grouped(bool bySource)
    signal unfold(var key)
    signal removed(var keys)
    signal wiped()
    signal copied(var key)
    signal opened(string what)
    signal reached(var key)            // to the app it came from, for items with "app"

    property string kind: ""
    property var picked: ({})
    property var wide: ({})
    property int shown: 60
    width: parent?.width ?? 0
    readonly property real room: width
    spacing: 8

    readonly property var kinds: [...new Set(items.map(i => i.kind))].sort()
    onKindsChanged: if (kind && !kinds.includes(kind)) kind = ""
    readonly property string typed: find.text.trim().toLowerCase()
    readonly property bool some: typed !== "" || kind !== ""
    readonly property var results: {
        const words = typed.split(/\s+/).filter(w => w)
        return items.filter(i => (!kind || i.kind === kind) && (!words.length || words.every(w => i.hay.includes(w))))
    }
    onTypedChanged: shown = 60
    onKindChanged: shown = 60
    readonly property var byKey: { const m = {}; for (const i of items) m["k" + i.key] = i; return m }
    readonly property var chosen: results.filter(i => picked[i.key]).map(i => i.key)      // never something that cannot be seen
    // grouped by app, only their names are there at first. A search opens them all
    property var turned: ({})
    onSomeChanged: turned = ({})
    onBySourceChanged: turned = ({})
    function isFolded(source: string): bool { return !some !== !!turned[source] }
    readonly property var groups: { const m = {}; if (bySource) for (const i of results) { const h = "a" + i.source; if (m[h]) m[h].push(i); else m[h] = [i] } return m }
    readonly property var rows: {
        const out = []
        if (bySource) {
            let left = shown
            for (const head of Object.keys(groups)) {
                out.push(head)
                if (isFolded(head.slice(1))) continue
                for (const i of groups[head].slice(0, Math.max(0, left))) out.push("k" + i.key)
                left -= groups[head].length
            }
            return out
        }
        let last = ""
        for (const i of results.slice(0, shown)) { const d = day(i); if (d !== last) { out.push("d" + d); last = d } out.push("k" + i.key) }
        return out
    }
    readonly property int open: bySource ? Object.keys(groups).reduce((all, g) => all + (isFolded(g.slice(1)) ? 0 : groups[g].length), 0) : results.length
    property date today: new Date()
    onVisibleChanged: if (visible) today = new Date(); else { picked = ({}); wide = ({}) }
    function day(i: var): string {
        const d = new Date(i.time), days = Math.round((new Date(today.getFullYear(), today.getMonth(), today.getDate()) - new Date(d.getFullYear(), d.getMonth(), d.getDate())) / 86400000)
        const name = days <= 0 ? "Today" : days === 1 ? "Yesterday" : Qt.formatDate(d, d.getFullYear() === today.getFullYear() ? "dddd d MMMM" : "dddd d MMMM yyyy")
        return i.before ? "Before " + Qt.formatDate(d, "d MMMM yyyy") : name
    }
    function short(time: real): string { const d = new Date(time); return d.toDateString() === today.toDateString() ? "" : Qt.formatDate(d, d.getFullYear() === today.getFullYear() ? "d MMM" : "d MMM yyyy") }
    function set(name: string, key: var, on: bool): void { const all = Object.assign({}, root[name]); if (on) all[key] = true; else delete all[key]; root[name] = all }
    function drop(keys: var): void { picked = ({}); removed(keys) }

    Field { id: find; width: parent.width; hint: root.hint }
    Choices {
        visible: root.sources && root.items.length > 0
        options: [{ value: false, text: "By day" }, { value: true, text: "By app" }]; value: root.bySource; onChosen: v => root.grouped(v)
    }
    Choices {
        visible: root.kinds.length > 1
        options: [{ value: "", text: "All" }, ...root.kinds.map(k => ({ value: k, text: k }))]; value: root.kind; onChosen: v => root.kind = v
    }
    Item {
        visible: root.items.length > 0
        width: parent.width; height: 34
        Label { height: parent.height; color: Theme.fgDim; text: root.chosen.length ? root.chosen.length + " selected" : root.results.length + (root.some ? " of " + root.items.length : "") + " " + root.noun }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8
            Button { visible: root.results.length > 0; filled: true; text: root.chosen.length === root.results.length ? "Select none" : "Select all"
                     onClicked: { const all = {}; if (root.chosen.length !== root.results.length) for (const i of root.results) all[i.key] = true; root.picked = all } }
            SureButton { visible: root.chosen.length > 0; label: "Delete selected"; question: "Really delete " + root.chosen.length + "?"; onConfirmed: root.drop(root.chosen) }
            SureButton { visible: !root.chosen.length && !root.some; label: "Delete all"; question: "Really delete all " + root.items.length + "?"; onConfirmed: { root.picked = ({}); root.wiped() } }
        }
    }
    Label { visible: root.results.length === 0; height: 34; color: Theme.muted; text: root.items.length ? "No results" : root.empty }
    Column {
        width: parent.width; spacing: 4
        Repeater {
            model: ScriptModel { values: root.rows }
            Item {
                id: row
                required property string modelData
                readonly property bool heading: modelData[0] === "d"
                readonly property bool app: modelData[0] === "a"
                readonly property var group: app ? root.groups[modelData] ?? [] : []
                readonly property bool folded: app && root.isFolded(modelData.slice(1))
                readonly property var e: root.byKey[modelData] ?? ({ key: -1, title: "", body: "", kind: "", source: "", time: 0 })
                readonly property bool on: !!root.picked[e.key]
                readonly property bool wide: !!root.wide[e.key]
                readonly property var more: root.details[e.key] ?? ({})
                width: root.width; height: heading || app ? 34 : box.height
                Label { visible: row.heading; height: parent.height; verticalAlignment: Text.AlignBottom; bottomPadding: 4; text: row.heading ? row.modelData.slice(1) : ""; color: Theme.accent }
                Item {
                    function forget(): void { sure.clicked() }      // the Delete key asks here as well
                    visible: row.app; anchors.fill: parent
                    Rectangle { anchors.fill: parent; color: folding.containsMouse ? Theme.hover : Theme.card }
                    Label { id: name; x: 12; width: Math.min(implicitWidth, 240); height: parent.height; elide: Text.ElideRight; text: (row.folded ? "▸ " : "▾ ") + row.modelData.slice(1); color: Theme.accent }
                    Label { id: count; anchors { left: name.right; leftMargin: 8 } height: parent.height; text: row.group.length; color: Theme.fgDim }
                    Label { visible: row.folded; anchors { left: count.right; leftMargin: 12; right: sure.left; rightMargin: 12 } height: parent.height; elide: Text.ElideRight; text: row.group[0]?.title ?? ""; color: Theme.muted; font.pixelSize: Theme.smallPx }
                    MouseArea { id: folding; anchors { fill: parent; rightMargin: sure.width + 12 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.set("turned", row.modelData.slice(1), !root.turned[row.modelData.slice(1)]) }
                    SureButton { id: sure; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } label: "Delete"; question: "Really delete " + row.group.length + "?"; onConfirmed: root.drop(row.group.map(i => i.key)) }
                }
                Rectangle {
                    id: box
                    function forget(): void { root.drop([row.e.key]) }      // the Delete key, see SettingsWindow
                    visible: !row.heading && !row.app
                    width: parent.width; height: words.height + 12
                    color: Theme.card
                    Rectangle { anchors.fill: parent; color: Theme.hover; visible: open.containsMouse }
                    MouseArea { id: open; anchors { fill: parent; leftMargin: 36; rightMargin: 3 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { if (!row.wide) root.unfold(row.e.key); root.set("wide", row.e.key, !row.wide); if (row.wide) Settings.unfolded(box) } }
                    Rectangle {
                        x: 12; y: 13; width: 16; height: 16; color: "transparent"; border { width: 1; color: row.on ? Theme.accent : Theme.muted }
                        Rectangle { anchors.centerIn: parent; visible: row.on; width: 10; height: 10; color: Theme.accent }
                    }
                    MouseArea { width: 36; height: 42; cursorShape: Qt.PointingHandCursor; onClicked: root.set("picked", row.e.key, !row.on) }
                    IconImage { id: icon; x: 40; y: 9; implicitSize: 24; source: row.e.icon ?? ""; visible: !!row.e.icon }
                    Column {
                        id: words
                        x: icon.visible ? 74 : 40; y: 6; width: parent.width - x - 44
                        Item {
                            width: parent.width; height: 30
                            Label { width: parent.width - about.width - 12; height: parent.height; text: row.e.title; textFormat: Text.PlainText; elide: Text.ElideRight }
                            Row {
                                id: about
                                anchors.right: parent.right; height: parent.height; spacing: 12
                                Label { height: parent.height; visible: text !== ""; text: row.e.source ?? ""; textFormat: Text.PlainText; width: Math.min(implicitWidth, 130); elide: Text.ElideRight; color: Theme.fgDim; font.pixelSize: Theme.smallPx }
                                Label { height: parent.height; text: row.e.kind; color: Theme.muted; font.pixelSize: Theme.smallPx }
                                Label { height: parent.height; visible: !row.e.before; text: (root.bySource ? root.short(row.e.time) + "  " : "") + Theme.time(new Date(row.e.time)); color: Theme.fgDim; font.pixelSize: Theme.smallPx }
                            }
                        }
                        Label {
                            visible: text !== ""; width: parent.width; bottomPadding: 4
                            text: { const t = row.wide && row.more.text !== undefined ? row.more.text : row.e.body ?? ""; return root.rich ? t.trim().replace(/\n/g, "<br>") : t }
                            textFormat: root.rich ? Text.StyledText : Text.PlainText
                            color: Theme.fgDim; font.pixelSize: Theme.smallPx; wrapMode: Text.Wrap; maximumLineCount: row.wide ? 200 : 2; elide: Text.ElideRight
                        }
                        Image { visible: row.wide && !!row.more.picture; source: visible ? "file://" + row.more.picture : ""; asynchronous: true; onStatusChanged: if (status === Image.Ready) Settings.unfolded(box)
                                fillMode: Image.PreserveAspectFit; sourceSize.width: 900
                                width: Math.min(parent.width, implicitWidth); height: visible && implicitWidth ? Math.min(320, width * implicitHeight / implicitWidth) : 0; horizontalAlignment: Image.AlignLeft }
                        Row {
                            visible: row.wide && (!!row.e.copy || !!row.e.file || !!row.e.link || !!row.e.app)
                            topPadding: 4; bottomPadding: 4; spacing: 8
                            Button { visible: !!row.e.copy; filled: true; text: "Copy"; onClicked: root.copied(row.e.key) }
                            Button { visible: !!row.e.file || !!row.e.link; filled: true; text: "Open"; onClicked: root.opened(row.e.file || row.e.link) }
                            Button { visible: !!row.e.app; filled: true; text: "Open " + row.e.source; onClicked: root.reached(row.e.key) }
                            Button { visible: !!row.e.file; filled: true; text: "Folder"; onClicked: root.opened(row.e.file.replace(/\/[^\/]*$/, "")) }
                        }
                    }
                    Button { anchors { right: parent.right; rightMargin: 8 } y: 7; width: 28; text: Theme.ic.close || "x"; ink: Theme.fgDim; onClicked: box.forget() }
                }
            }
        }
    }
    Button { visible: root.open > root.shown; width: parent.width; filled: true; text: "Show more"; onClicked: root.shown += 200 }
}
