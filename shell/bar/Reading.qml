import QtQuick
import Quickshell.Io
import qs.common

// a number read from a file now and then. Only exists when BAR_MODULES asks for it
BarItem {
    id: root
    property string file
    property int every: 3000
    property int percent: 0
    property int warnAt: 101
    property var read: text => 0

    text: String(percent).padStart(2, " ") + "%"
    glyphColor: percent >= warnAt ? Theme.urgent : Theme.accent
    textColor: percent >= warnAt ? Theme.urgent : Theme.fg

    FileView { id: view; path: root.file; onLoaded: root.percent = root.read(text()) }
    Timer { interval: root.every; running: root.file !== ""; repeat: true; onTriggered: view.reload() }
}
