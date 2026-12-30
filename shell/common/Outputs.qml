pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.common

// playing on several devices at once, see bin/outputs
Singleton {
    id: root
    readonly property var all: Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioSink && !isInner(n))
    readonly property bool several: isMulti(Pipewire.defaultAudioSink)
    property var chosen: []        // names of the devices, also the ones that are gone for a moment
    readonly property int here: all.filter(n => chosen.includes(n.name)).length
    property bool busy: false
    property string error: ""

    function isMulti(node: var): bool { return /^hyprdots_multi_/.test(node?.name ?? "") }
    // the streams PipeWire makes from the shared output to each device, and the parts of our filters, see bin/sound
    function isInner(node: var): bool { return /^(output\.hyprdots_multi_|hyprdots_(eq|mic))/.test(node.name ?? "") }

    function run(words: var): void {
        if (busy) return
        busy = true; error = ""
        Run.job(["outputs", ...words], "", (ok, text) => { busy = false; if (!ok) error = text; note.reload() })
    }
    function start(names: var): void { run(["set", ...names]) }
    function stop(): void { run(["off"]) }
    function toggle(name: string): void {
        const next = chosen.includes(name) ? chosen.filter(n => n !== name) : [...chosen, name]
        const there = next.filter(n => all.some(s => s.name === n))
        if (there.length) start(there)
    }

    FileView {
        id: note
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/hyprdots/outputs"
        printErrors: false
        onLoaded: { try { root.chosen = JSON.parse(text()).sinks } catch (e) { root.chosen = [] } }
        onLoadFailed: root.chosen = []
    }
    readonly property string current: Pipewire.defaultAudioSink?.name ?? ""   // a new one with every change
    onCurrentChanged: note.reload()
    // the last of them was switched off: back to the normal output, or there would be silence
    Timer { interval: 2500; running: root.several && root.chosen.length > 0 && root.here === 0 && !root.busy; onTriggered: root.stop() }
}
