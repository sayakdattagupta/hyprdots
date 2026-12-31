pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// everything that was copied, for its page in the settings. bin/clip does the work
Singleton {
    id: root
    property var list: []
    property var whole: ({})           // { id: { text } or { picture } }, once it was unfolded
    property int days: 30              // older ones are deleted, 0: never
    property int viewers: 0
    property bool loaded: false
    property string error: ""
    onDaysChanged: if (loaded) { file.setText(JSON.stringify({ days })); older(days) }
    onViewersChanged: if (viewers) load()
    function load(): void { Run.job(["clip", "history"], "", (ok, text) => { if (ok) try { list = JSON.parse(text) } catch (e) {} }) }
    function run(words: var): void { Run.job(["clip", ...words], "", (ok, text) => { error = ok ? "" : text.trim(); if (viewers) load() }) }
    function remove(ids: var): void { const gone = new Set(ids); list = list.filter(c => !gone.has(c.id)); run(["delete", ...ids]) }
    function older(than: int): void { if (than > 0) run(["older", String(than)]) }
    function wipe(): void { list = []; whole = ({}); run(["wipe"]) }
    function show(id: string): void {
        if (!whole[id]) Run.job(["clip", "show", id], "", (ok, text) => { if (ok) try { whole = Object.assign({}, whole, { [id]: JSON.parse(text) }) } catch (e) {} })
    }
    FileView {
        id: file
        path: Quickshell.statePath("clips.json")
        blockLoading: true; printErrors: false
        onLoaded: { try { root.days = JSON.parse(text()).days ?? 30 } catch (e) {} root.loaded = true }
        onLoadFailed: root.loaded = true
    }
    Timer { interval: 3600000; repeat: true; running: true; triggeredOnStart: true; onTriggered: root.older(root.days) }
    // changes whenever something is copied
    FileView {
        path: root.viewers ? (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/cliphist/times" : ""
        watchChanges: true; printErrors: false; preload: false
        onFileChanged: soon.restart()
    }
    Timer { id: soon; interval: 200; onTriggered: if (root.viewers) root.load() }
}
