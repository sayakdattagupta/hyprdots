pragma Singleton
import QtQuick
import Quickshell
import qs.common

// mouse, touchpad and keyboard. bin/controls changes theme.conf and Hyprland, the new values come back through the theme
Singleton {
    id: root
    readonly property var now: Object.assign({}, Theme.t.input ?? {}, waiting)
    property var waiting: ({})     // what was just changed, until it is there
    property string error: ""
    property var queue: []
    property bool running: false
    function set(values: var): void { waiting = Object.assign({}, waiting, values); queue = [...queue, values]; next() }
    function next(): void {
        if (running || !queue.length) return
        const all = Object.assign({}, ...queue), words = []
        queue = []; running = true; error = ""
        for (const k in all) words.push(k, all[k] === true ? "on" : all[k] === false ? "off" : String(all[k]))
        Run.job(["controls", "set", ...words], "", (ok, text) => { running = false; if (!ok) error = text.trim(); if (queue.length) next(); else done.restart() })
    }
    Timer { id: done; interval: 400; onTriggered: if (!root.running) root.waiting = {} }
}
