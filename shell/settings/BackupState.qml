pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// a backup that is being made or read. Lives longer than the page, bin/backup does the work
Singleton {
    id: root
    property var s: ({})           // { groups, remind, cloud, files, found, skipped, shortest }
    property string busy: ""       // save, check, look or restore
    property string file: ""       // and with which file
    property string step: ""
    property real part: 0          // 0 to 1
    property string error: ""
    property string status: ""
    function load(): void { Run.job(["backup", "json"], "", (ok, text) => { if (ok) try { s = JSON.parse(text) } catch (e) {} else error = text.trim() }) }
    function set(name: string, value: string): void { error = ""; Run.job(["backup", "set", name, value], "", (ok, text) => { if (!ok) error = text.trim(); load() }) }
    function fresh(): void { error = ""; status = "" }
    // words: what bin/backup gets. The password only goes through its stdin
    function start(words: var, password: string, done: var): void {
        if (busy) return
        fresh(); busy = words[0]; file = words[1] ?? ""; step = ""; part = 0
        work.createObject(root, { command: [Run.root + "/bin/backup", ...words], password: password, done: done, running: true })
    }
    signal stop()
    Component {
        id: work
        Process {
            id: process
            property string password
            property var done
            property var answer: null
            property bool stopped: false
            stdinEnabled: true
            onStarted: { write(password + "\n"); password = ""; stdinEnabled = false }
            stdout: SplitParser {
                onRead: line => {
                    let m
                    try { m = JSON.parse(line) } catch (e) { return }
                    if (m.total !== undefined) { root.step = m.step; root.part = m.total ? m.done / m.total : 0 }
                    else process.answer = m
                }
            }
            stderr: StdioCollector { id: said }
            onExited: code => Qt.callLater(() => {
                root.busy = ""; root.file = ""
                if (code === 0) process.done(process.answer ?? {})
                else if (!process.stopped) root.error = said.text.trim().split("\n").pop() || "That did not work"
                root.load(); process.destroy()
            })
            readonly property Connections ending: Connections { target: root; function onStop() { process.stopped = true; process.running = false } }
        }
    }
}
