pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    id: root
    property string page: "Overview"
    property bool open: false
    // the left side: name, symbol and the pages it holds. More than one become tabs
    readonly property var groups: [
        { name: "Overview", icon: "overview", pages: ["Overview"] }, { name: "Network", icon: "network", pages: ["Network", "Sharing"] }, { name: "Screen", icon: "screen", pages: ["Screen"] }, { name: "Printing", icon: "print", pages: ["Printing", "Scanning"] },
        { name: "Power", icon: "power", pages: ["Power", "Sleep and lid"] }, { name: "Performance", icon: "memory", pages: ["Monitor", "Graphics memory"] },
        { name: "Theme", icon: "theme", pages: ["Theme", "Look", "Animations"] },
        { name: "Controls", icon: "keys", pages: ["Pointer", "Keybinds"] }]
    readonly property var group: groups.find(g => g.pages.includes(page)) ?? groups[0]
    readonly property bool tabs: group.pages.length > 1
    function show(name: string): void {
        if (name) page = name
        // already open somewhere: bring it here
        if (open) Hyprland.dispatch('hl.dsp.focus({ window = "title:^(hyprdots settings)$" })')
        open = true
    }
    IpcHandler {   // for the launcher: qs ipc call settings open Scanning
        target: "settings"
        function open(name: string): void { if (root.groups.some(g => g.pages.includes(name))) root.show(name) }
    }
    function toggle(name: string): void { if (open && page === name) open = false; else show(name) }
}
