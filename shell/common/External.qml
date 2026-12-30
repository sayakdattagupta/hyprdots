pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// phones, sticks and drives that are plugged in. bin/plugged does the work, the kernel says when to look
Singleton {
    id: root
    property var list: []          // { id, kind: phone | camera | drive, name, eject, needs, parts: [{ id, name, mounted, locked, size, free }] }
    readonly property bool phone: list.some(d => d.kind === "phone")
    readonly property bool drive: list.some(d => d.kind !== "phone")
    property string busy: ""       // what is being opened or ejected
    property string status: ""
    property bool bad: false
    signal listed()                // looked again, something may have been plugged in
    property bool looking: false
    property bool again: false

    function load(): void {
        if (looking) { again = true; return }
        looking = true
        Run.job(["plugged", "json"], "", (ok, text) => {
            looking = false
            if (ok) try { list = JSON.parse(text) } catch (e) {}
            listed()
            if (again) { again = false; load() }
        })
    }
    function run(what: string, id: string, done: var): void {
        if (busy) return
        busy = what + " " + id; status = ""; bad = false
        Run.job(["plugged", what, id], "", (ok, text) => { busy = ""; bad = !ok; status = ok ? "" : text.trim(); if (ok) done(text.trim()); load() })
    }
    function open(id: string, then: var): void { run("open", id, where => { Run.script("defaults", "files", where); then() }) }
    function eject(device: var): void { const name = device.name; run("eject", device.id, () => status = "You can unplug " + name + " now") }

    Component.onCompleted: load()
    Process {
        command: ["udevadm", "monitor", "--udev", "--subsystem-match=usb/usb_device", "--subsystem-match=block"]
        running: !retry.running
        stdout: SplitParser { onRead: line => { if (line.startsWith("UDEV ")) { soon.restart(); later.restart() } } }
        onExited: retry.start()       // and then again
    }
    Timer { id: retry; interval: 10000 }
    Timer { id: soon; interval: 500; onTriggered: root.load() }
    Timer { id: later; interval: 2500; onTriggered: root.load() }      // a phone takes a moment to say what it is
}
