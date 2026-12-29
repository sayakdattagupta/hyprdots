pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

Singleton {
    id: root
    property string page: "Overview"
    property bool open: false
    // the left side: name, symbol and the pages it holds. More than one become tabs
    readonly property var groups: [
        { name: "Overview", icon: "overview", pages: ["Overview"] }, { name: "Network", icon: "network", pages: ["Network", "Sharing"] }, { name: "Screen", icon: "screen", pages: ["Screen"] },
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
    function toggle(name: string): void { if (open && page === name) open = false; else show(name) }
}
