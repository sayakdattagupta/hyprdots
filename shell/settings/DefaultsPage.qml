import QtQuick
import Quickshell
import qs.common

// which program opens what
Page {
    id: page
    name: "Default programs"
    property var list: []          // the kinds
    property var single: []        // single types with a program of their own
    property var types: []         // every type there is
    property string open: ""       // the kind or type whose programs are shown, "+" while one is being added
    property string adding: ""     // the type that still needs its program
    property string other: ""      // all programs are shown for this kind
    property string error: ""
    onVisibleChanged: if (visible) load(); else open = adding = other = ""
    Component.onCompleted: if (visible) load()
    function load(): void { Run.job(["defaults", "json"], "", (ok, text) => { if (ok) try { const j = JSON.parse(text); list = j.kinds; single = j.single } catch (e) {} }) }
    onOpenChanged: { other = ""; error = ""; if (open === "+" && !types.length) Run.job(["defaults", "types"], "", (ok, text) => { if (ok) try { types = JSON.parse(text) } catch (e) {} }) }
    function set(kind: string, id: string): void { error = ""; Run.job(["defaults", "set", kind, id], "", (ok, text) => { if (!ok) error = text.trim(); load() }) }
    function one(type: string, id: string): void { error = ""; Run.job(["defaults", "one", type, id], "", (ok, text) => { if (!ok) error = text.trim(); load() }) }
    // every program, and any command
    component Programs: FindList {
        hint: "Program or command"
        items: DesktopEntries.applications.values.filter(a => !a.noDisplay || a.id === "hyprdots-editor").map(a => ({ value: a.id.replace(/\.desktop$/, "") + ".desktop", text: a.name })).sort((a, b) => a.text.toLowerCase() < b.text.toLowerCase() ? -1 : a.text.toLowerCase() > b.text.toLowerCase() ? 1 : a.value < b.value ? -1 : 1)
        extra: typed => typed ? [{ value: "run " + typed, text: "Command: " + typed, note: "" }] : []
    }
    Label { visible: page.error !== ""; width: parent.width; wrapMode: Text.Wrap; text: page.error; color: Theme.urgent }
    Setting {
        title: "Opens with"; words: "default program application browser links mail pdf pictures photos videos music text code documents files archives"
        below: Column {
            width: parent.width
            Repeater {
                model: page.list.map(k => k.kind)
                Column {
                    id: kind
                    required property string modelData
                    readonly property var k: page.list.find(x => x.kind === modelData) ?? ({ options: [] })
                    readonly property bool opened: page.open === modelData
                    width: parent.width
                    Item {
                        width: parent.width; height: 34
                        Label { height: parent.height; text: kind.k.title ?? ""; color: Theme.fgDim }
                        Row {
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8
                            Button { filled: true; visible: kind.k.own ?? false; text: "Reset"; onClicked: page.set(kind.modelData, "-") }
                            Button { filled: true; text: (kind.opened ? "▴ " : "▾ ") + (kind.k.options.find(o => o.id === kind.k.now)?.name ?? "None"); onClicked: page.open = kind.opened ? "" : kind.modelData }
                        }
                    }
                    Repeater {
                        model: kind.opened ? kind.k.options : []
                        Button {
                            required property var modelData
                            readonly property bool on: modelData.id === kind.k.now
                            x: 12; width: kind.width - 12; stretch: true; text: Theme.bullet(on) + modelData.name; ink: on ? Theme.accent : Theme.fg
                            onClicked: { const p = page, what = kind.modelData, id = modelData.id; p.open = ""; p.set(what, id) }
                        }
                    }
                    Button { visible: kind.opened && page.other !== kind.modelData; x: 12; width: kind.width - 12; stretch: true; text: "Other…"; ink: Theme.fgDim; onClicked: page.other = kind.modelData }
                    Loader { x: 12; width: parent.width - 12; active: kind.opened && page.other === kind.modelData; visible: active; sourceComponent: Programs { onChosen: v => { const p = page, what = kind.modelData; p.open = ""; p.set(what, v) } } }
                }
            }
        }
    }
    Setting {
        title: "Single file types"; words: "extension ending mime custom association add link protocol magnet command"
        tip: "They go before the ones above. Also for links like magnet: and for endings nobody knows"
        Button { filled: true; text: page.open === "+" ? "Close" : "Add"; onClicked: { page.adding = ""; page.open = page.open === "+" ? "" : "+" } }
        below: [
            Loader {
                width: parent.width; active: page.open === "+" && page.adding === ""; visible: active
                sourceComponent: FindList {
                    hint: "png, .xyz or magnet:"; items: page.types
                    // an ending or a link that is not in the list
                    extra: typed => /^\.[\w+-]+(\.[\w+-]+)*$/.test(typed) && !page.types.some(t => (" " + t.more + " ").includes(" " + typed.toLowerCase() + " ")) ? [{ value: typed, text: "New file type", note: typed }]
                                  : /^[A-Za-z][\w+.-]*:$/.test(typed) && !page.types.some(t => t.value === "x-scheme-handler/" + typed.slice(0, -1).toLowerCase()) ? [{ value: typed, text: "Links", note: typed }] : []
                    onChosen: v => page.adding = v
                }
            },
            Label { visible: page.adding !== ""; height: 28; color: Theme.fgDim; text: { const t = page.types.find(t => t.value === page.adding); return "Open " + (t ? t.text + (t.note ? "  " + t.note : "") : page.adding) + " with" } },
            Loader { width: parent.width; active: page.adding !== ""; visible: active; sourceComponent: Programs { onChosen: v => { const p = page, type = p.adding; p.adding = ""; p.open = ""; p.one(type, v) } } },
            Column {
                width: parent.width
                Repeater {
                    model: page.single.map(o => o.type)
                    Column {
                        id: one
                        required property string modelData
                        readonly property var o: page.single.find(x => x.type === modelData) ?? ({})
                        readonly property bool opened: page.open === modelData
                        width: parent.width
                        Item {
                            width: parent.width; height: 34
                            Label { id: what; height: parent.height; width: Math.min(implicitWidth, parent.width - act.width - 20); elide: Text.ElideRight; text: one.o.name ?? ""; textFormat: Text.PlainText }
                            Label { anchors { left: what.right; leftMargin: 10; right: act.left; rightMargin: 10 } height: parent.height; elide: Text.ElideRight; text: one.o.ends ?? ""; color: Theme.fgDim }
                            Row {
                                id: act
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8
                                Button { filled: true; text: "Remove"; onClicked: { page.open = ""; page.one(one.modelData, "-") } }
                                Button { filled: true; stretch: true; width: Math.min(implicitWidth, 260); text: (one.opened ? "▴ " : "▾ ") + (one.o.program ?? ""); onClicked: page.open = one.opened ? "" : one.modelData }
                            }
                        }
                        Loader { x: 12; width: parent.width - 12; active: one.opened; visible: active; sourceComponent: Programs { now: one.o.now; onChosen: v => { const p = page, type = one.modelData; p.open = ""; p.one(type, v) } } }
                    }
                }
            }
        ]
    }
}
