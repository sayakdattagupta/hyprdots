import QtQuick
import Quickshell.Io

// for sliders: runs one command at a time, always with the newest value, so dragging never lags behind
QtObject {
    id: root
    property var command: value => []
    property var waiting: undefined
    readonly property bool busy: waiting !== undefined || process.running
    function send(value) { waiting = value; next() }
    function next() {
        if (process.running || waiting === undefined) return
        process.command = command(waiting)
        waiting = undefined
        process.running = true
    }
    property Process process: Process { onExited: Qt.callLater(root.next) }
}
