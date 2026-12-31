import QtQuick
import qs.common
import qs.menu

// every key, as Hyprland has it bound right now. A click on one waits for the new one, bin/keys does the work
Page {
    id: page
    name: "Keybinds"
    property var groups: []
    property string at: ""             // the shortcut that is being changed, "+" is a new one of your own
    property int which: -1             // which of its keys, -1 for one more
    property string error: ""
    property var taken: null           // what was refused because something else uses it
    readonly property bool changed: groups.some(g => g.rows.some(r => r.own))
    // "super+w": exactly these keys together
    readonly property var combo: { const parts = query.toLowerCase().split("+").map(q => q.trim()).filter(q => q); return query.includes("+") && parts.length ? parts : null }
    // eighty rows: only made when somebody looks at them, or searches
    readonly property bool needed: Settings.page === name || query !== ""
    onNeededChanged: if (needed) load(); else groups = []
    Component.onCompleted: if (needed) load()
    onVisibleChanged: if (!visible) { recorder.stop(); clear() }
    function load(): void { Run.job(["keys", "json"], "", (ok, text) => { if (ok) try { groups = JSON.parse(text) } catch (e) {} }) }
    function clear(): void { at = ""; which = -1; error = ""; taken = null }
    function row(about: string): var { for (const g of groups) for (const r of g.rows) if (r.about === about) return r; return null }
    function record(about: string, i: int): void { recorder.stop(); clear(); at = about; which = i; recorder.start() }
    function save(words: var): void {
        const about = at
        Run.job(["keys", ...words], "", (ok, text) => {
            if (ok) { clear(); if (words[0] === "add") { called.text = ""; command.text = "" } }
            else { at = about; error = text.trim(); taken = /^Already used/.test(error) ? words : null }
            load()
        })
    }
    function use(keys: string): void {
        if (at === "+") return save(["add", called.text, command.text, keys])
        const raw = [...(row(at)?.raw ?? [])]
        if (which < 0) raw.push(keys); else raw[which] = keys
        save(["set", at, ...raw])
    }
    function drop(): void { recorder.stop(); save(["set", at, ...(row(at)?.raw ?? []).filter((k, i) => i !== which)]) }
    KeyRecorder { id: recorder; onCaught: keys => page.use(keys); onEnded: page.clear() }

    component Asking: Row {      // in place of the keys, while new ones are awaited
        property bool removable: false
        spacing: 8
        Label { height: 28; text: recorder.waiting ? "Press the new keys" : ""; color: Theme.accent }
        Button { visible: parent.removable && recorder.waiting; filled: true; text: "Remove"; onClicked: page.drop() }
        Button { visible: recorder.waiting; filled: true; text: "Cancel"; onClicked: { recorder.stop(); page.clear() } }
    }
    component Refused: Item {
        width: parent?.width ?? 0; height: 34
        Label { height: parent.height; width: parent.width - buttons.width - 12; elide: Text.ElideRight; text: page.error; color: Theme.urgent }
        Row {
            id: buttons
            anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8
            Button { visible: !!page.taken; filled: true; text: "Use it here instead"; onClicked: page.save([...page.taken, "--take"]) }
            Button { filled: true; text: "Close"; onClicked: page.clear() }
        }
    }

    Setting {
        title: "Main key"; words: "mod super windows alt modifier keybinds"
        tip: "Nearly all shortcuts begin with it. Programs do not use the Windows key themselves, but many use Alt"
        about: Theme.mod === "Alt" ? "Alt shortcuts of programs do not work" : ""
        Choices { options: [{ value: "Super", text: "Super (Windows)" }, { value: "Alt", text: "Alt" }]; value: Theme.mod; onChosen: v => Run.job(["theme-set", "MOD", v === "Alt" ? "Mod1" : "Mod4"], "", (ok, text) => { page.error = ok ? "" : text.trim(); page.load() }) }
    }
    Setting {
        title: "Swap Alt and Windows"; words: "swapped keyboard mac exchange"
        tip: "For an external keyboard where these two arrive the wrong way round. The keyboard of the laptop stays as it is"
        Toggle { on: ControlState.now.KB_SWAP ?? false; onToggled: on => ControlState.set({ KB_SWAP: on }) }
    }
    Setting {
        title: "Training"; words: "learn practise keyboard shortcuts navigation exercise quiz"; tip: "Asks for shortcuts, or lets you practise moving with the arrows. Nothing is really done"
        Button { filled: true; text: "Start"; onClicked: Training.start() }
    }
    Setting {
        title: "New shortcut"; words: "own custom add program command key"; tip: "Runs a program or a command, like firefox"
        below: [
            Row {
                id: fields
                width: parent.width; spacing: 8
                Field { id: called; width: Math.round((fields.width - 16 - go.width) * 0.4); implicitHeight: 28; hint: "Name"; onAccepted: command.grab() }
                Field { id: command; width: fields.width - 16 - go.width - called.width; implicitHeight: 28; hint: "Program or command"; onAccepted: if (go.enabled) page.record("+", -1) }
                Button { id: go; filled: true; enabled: called.text.trim() !== "" && command.text.trim() !== ""; text: "Set keys"; onClicked: page.record("+", -1) }
            },
            Asking { visible: page.at === "+" && recorder.waiting },
            Refused { visible: page.at === "+" && page.error !== "" }
        ]
    }
    Repeater {
        model: page.groups
        Rectangle {
            id: card
            required property var modelData
            // what Page looks for when it searches
            readonly property string title: modelData.name
            readonly property bool available: true
            readonly property var rows: modelData.rows.filter(r => page.combo ? r.keys.some(k => page.combo.every(q => k.some(x => x.toLowerCase() === q)))
                                                            : page.matches(modelData.name + " " + r.about + " " + r.keys.map(k => k.join(" ")).join(" ")))
            readonly property bool found: rows.length > 0
            visible: found
            width: page.width; height: body.height + 22
            color: Theme.card; radius: Theme.radiusSmall
            Column {
                id: body
                x: Theme.thin ? 14 : 0; y: 11; width: parent.width - 2 * x
                Label { text: card.modelData.name; color: Theme.fgDim; font.bold: true; height: 30 }
                Repeater {
                    model: card.rows
                    Column {
                        id: line
                        required property var modelData
                        readonly property bool mine: page.at === modelData.about
                        width: body.width
                        Item {
                            readonly property bool tight: side.width > 0 && width - side.width < 140      // the keys go below
                            width: parent.width; height: tight ? 60 : 34
                            Label { height: parent.tight ? 30 : parent.height; width: parent.tight ? parent.width : parent.width - side.width - 16; text: line.modelData.about; elide: Text.ElideRight }
                            Row {
                                id: side
                                anchors.right: parent.right; y: parent.tight ? 30 : 3
                                transformOrigin: Item.Right; scale: Math.min(1, parent.width / Math.max(1, width))      // several long ones in a very narrow window
                                spacing: 8
                                Asking { visible: line.mine && recorder.waiting; removable: page.which >= 0 }
                                Repeater {
                                    model: line.mine && recorder.waiting ? [] : line.modelData.keys
                                    Rectangle {
                                        id: combo
                                        required property var modelData
                                        required property int index
                                        readonly property bool open: line.modelData.edit && index < line.modelData.raw.length
                                        width: caps.width + 8; height: 28; radius: Theme.radiusSmall; anchors.verticalCenter: parent?.verticalCenter
                                        color: area.containsMouse && open ? Theme.hover : "transparent"
                                        Row { id: caps; anchors.centerIn: parent; spacing: 4; Repeater { model: combo.modelData; KeyCap { required property var modelData; text: modelData } } }
                                        MouseArea { id: area; anchors.fill: parent; enabled: combo.open; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: page.record(line.modelData.about, combo.index) }
                                    }
                                }
                                Label { visible: !line.modelData.keys.length && !(line.mine && recorder.waiting); height: 28; text: "Off"; color: Theme.fgDim }
                                Button { visible: line.modelData.own && !(line.mine && recorder.waiting); text: "Reset"; onClicked: { page.clear(); page.at = line.modelData.about; page.save(["reset", line.modelData.about]) } }
                                SureButton { visible: line.modelData.yours && !(line.mine && recorder.waiting); filled: false; label: "Delete"; onConfirmed: { page.clear(); page.at = line.modelData.about; page.save(["remove", line.modelData.about]) } }
                                Button { visible: line.modelData.edit && !(line.mine && recorder.waiting); width: 28; text: "+"; ink: Theme.fgDim; onClicked: page.record(line.modelData.about, -1) }
                            }
                        }
                        Loader { width: parent.width; active: line.mine && page.error !== "" && !recorder.waiting; visible: active; sourceComponent: Refused {} }
                    }
                }
            }
        }
    }
    Setting { title: "All shortcuts"; words: "reset default keys"; available: page.changed; SureButton { label: "Reset"; question: "Reset all?"; onConfirmed: page.save(["reset"]) } }
}
