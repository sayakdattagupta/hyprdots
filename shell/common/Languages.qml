pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.common

// the languages of the keyboard: which there are, and which one is on
Singleton {
    id: root
    readonly property var list: (Theme.t.input?.KB_LAYOUT ?? "us").split(",").map((l, i) => ({ layout: l, variant: (Theme.t.input?.KB_VARIANT ?? "").split(",")[i] ?? "" }))
    property int at: 0
    readonly property bool several: list.length > 1
    readonly property string now: (list[at]?.layout ?? "").toUpperCase()
    onListChanged: look()
    function look(): void { if (!ask.running) ask.running = true }
    function next(): void { Run.script("controls", "next") }
    Process {
        id: ask
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector { onStreamFinished: { try { const k = JSON.parse(text.replace(/: none\b/g, ": null")).keyboards;      // that is how Hyprland writes it for keyboards that are none
                                                       root.at = (k.find(x => x.main) ?? k[0])?.active_layout_index ?? 0 } catch (e) {} } }
    }
    Connections { target: Hyprland; function onRawEvent(event) { if (event.name === "activelayout") root.look() } }
    Component.onCompleted: look()
}
