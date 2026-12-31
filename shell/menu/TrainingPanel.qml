import QtQuick
import Quickshell.Wayland
import qs.common
import qs.settings

// asks for shortcuts one after the other, or lets you move over a board with the arrows. Nothing is really done meanwhile
Overlay {
    id: root
    WlrLayershell.namespace: "hyprdots-training"
    boxWidth: 620
    closeOutside: false
    helped: true
    property string stage: "start"     // start, ask, pause, board, end
    property string set: "daily"
    property var asked: []             // the questions of this round
    property int at: 0
    property string pressed: ""        // what was wrong
    property bool right: false
    property bool failed: false        // this one was not known at first
    property var missed: []
    property real began: 0
    property int took: 0
    readonly property var q: asked[at] ?? null
    help: stage === "ask" ? [[["Enter"], "Show the keys"], [["Esc"], "Stop"]] : stage === "board" ? [[["↑", "↓", "←", "→"], "Move"], [["Enter"], "Press"], [["Esc"], "Stop"]] : []
    Component.onCompleted: { Training.load(() => ready.start()); show(); steer.forceActiveFocus() }
    // the button one most likely wants is chosen, so Enter is enough
    onStageChanged: ready.start()
    Timer { id: ready; interval: 40; onTriggered: { const b = root.stage === "start" ? practise : root.stage === "end" ? (root.missed.length ? repeat : again) : root.stage === "pause" ? goOn : null; if (b) { steer.forceActiveFocus(); steer.pick(b, true) } } }
    onDismissed: { recorder.stop(); leave.start() }
    Timer { id: leave; interval: Theme.slow + 100; onTriggered: Training.open = false }

    function begin(list: var): void {
        if (!list.length) return
        asked = list; at = 0; missed = []; began = Date.now(); stage = "ask"
        fresh(); steer.on = false; recorder.start()
    }
    function fresh(): void { pressed = ""; right = false; failed = false }
    function wrong(): void { if (failed) return; failed = true; missed = [...missed, q]; Training.note(q.about, false) }
    function answer(keys: string): void {
        if (stage !== "ask" || right) return
        if (!q.keys.some(k => Training.same(k, keys))) { pressed = keys; return wrong() }
        right = true; pressed = ""
        if (!failed) Training.note(q.about, true)
        next.start()
    }
    Timer { id: next; interval: root.failed ? 900 : 450; onTriggered: if (root.at + 1 < root.asked.length) { root.at++; root.fresh() } else root.finish() }
    function finish(): void { took = Math.round((Date.now() - began) / 1000); recorder.stop(); stage = "end"; steer.forceActiveFocus() }

    // --- the board
    readonly property int across: 6
    readonly property int down: 4
    property int goal: 0
    property int hits: 0
    property int steps: 0
    property int best: 0
    function board(): void { stage = "board"; hits = 0; steps = 0; best = 0; began = Date.now(); goal = 8; place.start() }
    Timer { id: place; interval: 30; onTriggered: { steer.forceActiveFocus(); steer.pick(tiles.itemAt(0), true); root.steps = 0; root.best = root.far(0, root.goal) } }
    function far(a: int, b: int): int { return Math.abs(a % across - b % across) + Math.abs(Math.floor(a / across) - Math.floor(b / across)) }
    function hit(i: int): void {
        if (i !== goal) return
        if (++hits === 10) { took = Math.round((Date.now() - began) / 1000); stage = "end"; asked = []; return }
        let n = goal
        while (far(n, goal) < 2) n = Math.floor(Math.random() * across * down)
        best += far(goal, n); goal = n
    }

    KeyRecorder {
        id: recorder
        keep: true
        plain: event => {      // Enter shows the answer, everything else without Ctrl, Alt or the main key may be one, like Print
            if (event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter) return false
            if (!root.right) { root.pressed = ""; root.wrong() }
            return true
        }
        onCaught: keys => root.answer(keys)
        onEnded: { if (root.stage === "ask") root.stage = late ? "pause" : "start"; steer.forceActiveFocus() }
    }
    Steer {
        id: steer
        width: parent.width; height: body.implicitHeight
        focus: true
        onClosed: if (root.stage === "start") root.hide(); else root.stage = "start"
        onAtChanged: if (root.stage === "board") root.steps++
        Column {
            id: body
            width: parent.width; spacing: 16

            Item {
                width: parent.width; height: 28
                Label { height: parent.height; text: root.stage === "ask" ? root.at + 1 + " of " + root.asked.length : root.stage === "board" ? root.hits + 1 + " of 10" : "Keyboard training"; font.bold: true }
                Button { anchors.right: parent.right; filled: true; text: root.stage === "start" ? "Close" : "Stop"; onClicked: { recorder.stop(); if (root.stage === "start") root.hide(); else { root.stage = "start"; steer.forceActiveFocus() } } }
            }

            // --- what to practise
            Column {
                visible: root.stage === "start"; width: parent.width; spacing: 8
                Choices {
                    options: [{ value: "daily", text: "Daily" }, { value: "windows", text: "Windows" }, { value: "workspaces", text: "Workspaces" }, { value: "everything", text: "Everything" }, ...(Training.count("weak") ? [{ value: "weak", text: "Weak spots" }] : [])]
                    value: root.set; onChosen: v => root.set = v
                }
                Item {
                    width: parent.width; height: 34
                    Label { height: parent.height; color: Theme.fgDim; text: Training.all.length ? Training.learned + " of " + Training.all.length + " shortcuts known" : "" }
                    SureButton { anchors { right: parent.right; verticalCenter: parent.verticalCenter } visible: Object.keys(Training.known).length > 0; label: "Reset"; onConfirmed: Training.forget() }
                }
                Row { spacing: 8
                    Button { id: practise; filled: true; color: Theme.accent; ink: Theme.onAccent; enabled: Training.all.length > 0; text: "Practise shortcuts"; onClicked: root.begin(Training.choose(root.set, 10)) }
                    Button { filled: true; text: "Practise moving"; onClicked: root.board() } }
            }

            // --- a question
            Column {
                visible: root.stage === "ask"; width: parent.width; spacing: 16
                Label { width: parent.width; height: 42; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: root.q?.about ?? ""; font.pixelSize: Theme.fontPx + 4; font.bold: true }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; height: 28; spacing: 16
                    Repeater {
                        model: root.right || root.failed ? root.q?.keys ?? [] : []
                        Row { required property string modelData; spacing: 4; Repeater { model: Training.shown(parent.modelData); KeyCap { required property string modelData; text: modelData; border.color: root.right ? Theme.ok : Theme.overlay } } }
                    }
                    Label { visible: !root.right && !root.failed; height: 28; text: "Press the keys"; color: Theme.muted }
                }
                Label { width: parent.width; height: 24; horizontalAlignment: Text.AlignHCenter; color: root.right ? Theme.ok : Theme.urgent; text: root.right ? "Right" : root.pressed ? "That was " + Training.shown(root.pressed).join("+") : "" }
                Meter { total: Math.max(1, root.asked.length); parts: [{ size: root.at + (root.right ? 1 : 0), color: Theme.accent }] }
            }
            Column {
                visible: root.stage === "pause"; width: parent.width; spacing: 16
                Label { text: "Paused"; color: Theme.fgDim }
                Button { id: goOn; filled: true; text: "Go on"; onClicked: { root.stage = "ask"; recorder.start() } }
            }

            // --- moving
            Grid {
                visible: root.stage === "board"; columns: root.across; spacing: 8
                Repeater {
                    id: tiles
                    model: root.stage === "board" ? root.across * root.down : 0
                    Rectangle {
                        required property int index
                        width: Math.floor((body.width - (root.across - 1) * 8) / root.across); height: 42
                        color: index === root.goal ? Theme.accent : area.containsMouse ? Theme.hover : Theme.alpha(Theme.overlay, 0.4)
                        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: root.hit(parent.index) }
                    }
                }
            }

            // --- how it went
            Column {
                visible: root.stage === "end"; width: parent.width; spacing: 8
                Label { height: 30; text: root.asked.length ? root.asked.length - root.missed.length + " of " + root.asked.length + " known, in " + root.took + " seconds" : "Done in " + root.took + " seconds, with " + root.steps + " steps. " + root.best + " would have been enough" }
                Repeater {
                    model: root.stage === "end" ? root.missed : []
                    Item {
                        required property var modelData
                        width: body.width; height: 30
                        Label { height: parent.height; width: parent.width - caps.width - 16; elide: Text.ElideRight; text: parent.modelData.about; color: Theme.fgDim }
                        Row { id: caps; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 4; Repeater { model: Training.shown(parent.parent.modelData.keys[0]); KeyCap { required property string modelData; text: modelData } } }
                    }
                }
                Row { spacing: 8; topPadding: 8
                    Button { id: repeat; visible: root.missed.length > 0; filled: true; color: Theme.accent; ink: Theme.onAccent; text: "Repeat these"; onClicked: root.begin(root.missed.slice()) }
                    Button { id: again; filled: true; text: "Again"; onClicked: if (root.asked.length) root.begin(Training.choose(root.set, 10)); else root.board() }
                    Button { filled: true; text: "Done"; onClicked: root.hide() } }
            }
        }
    }
}
