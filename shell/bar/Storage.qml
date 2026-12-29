import QtQuick
import Quickshell.Io
import qs.common

Reading {
    id: root
    warnAt: 90
    glyph: Theme.ic.disk ?? "DSK"
    Process {
        id: df
        command: ["df", "--output=pcent", "/"]
        running: true
        stdout: StdioCollector { onStreamFinished: root.percent = parseInt(text.split("\n")[1]) || 0 }
    }
    Timer { interval: 60000; running: true; repeat: true; onTriggered: df.running = true }
}
