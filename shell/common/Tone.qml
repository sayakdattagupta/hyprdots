pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.common

// equaliser and noise filter. bin/sound does the work, this tells it when another output is used
Singleton {
    id: root
    property var s: ({})           // { noise: { on, strength }, eq: { device: { on, gains } }, ready, bands }
    property string busy: ""
    property string error: ""
    // several outputs at once have a new name with every change
    readonly property string device: (Pipewire.defaultAudioSink?.name ?? "").replace(/^(hyprdots_multi)_[ab]$/, "$1")
    readonly property var now: s.eq?.[device] ?? ({ on: false, gains: Array(10).fill(0) })
    readonly property bool several: Object.keys(s.eq ?? {}).length > 0
    onDeviceChanged: if (device && several) Run.job(["sound", "follow", device], "", null)
    Component.onCompleted: load()
    function load(): void { Run.job(["sound", "json"], "", (ok, text) => { if (ok) try { s = JSON.parse(text) } catch (e) {} }) }
    function run(what: string, words: var): void {
        if (busy) return
        busy = what; error = ""
        Run.job(["sound", ...words], "", (ok, text) => { busy = ""; if (!ok) error = text.trim(); load() })
    }
}
