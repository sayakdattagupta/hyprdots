pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.common

Singleton {
    id: root
    property string page: "Overview"
    property bool open: false
    // the left side: name, symbol and the pages it holds. More than one become tabs
    readonly property var groups: [
        { name: "Overview", icon: "overview", pages: ["Overview", "Date and time"] }, { name: "Network", icon: "network", pages: ["Wi-Fi", "Bluetooth", "Sharing", "Security"] }, { name: "Screen", icon: "screen", pages: ["Screen"] }, { name: "Sound", icon: "sound", pages: ["Sound"] }, { name: "Programs", icon: "programs", pages: ["Default programs", "Startup", "Notifications"] },
        { name: "Devices", icon: "devices", pages: ["Connected", "Webcam", "Printing", "Scanning"] },
        { name: "Power", icon: "power", pages: ["Power", "Battery", "Sleep and lid"] }, { name: "Performance", icon: "memory", pages: ["Monitor", "Graphics memory"] },
        { name: "Storage", icon: "storage", pages: ["Drives", "Usage", "Backup"] }, { name: "Updates", icon: "updates", pages: ["Updates", "History", "Restore points"] },
        { name: "Theme", icon: "theme", pages: ["Theme", "Look", "Fonts", "Animations"] },
        { name: "Controls", icon: "keys", pages: ["Pointer", "Gestures", "Keyboard", "Keybinds"] }]
    readonly property var group: groups.find(g => g.pages.includes(page)) ?? groups[0]
    function there(name: string): string { return groups.some(g => g.pages.includes(name)) ? name : groups.find(g => g.name === name)?.pages[0] ?? "" }   // a topic opens its first page
    function show(name: string): void {
        page = there(name) || page
        if (open) Windows.bring(Windows.ours("settings"))   // hidden, or on another workspace
        open = true
    }
    IpcHandler {   // for the launcher: qs ipc call settings open Scanning
        target: "settings"
        function open(name: string): void { if (root.there(name)) root.show(name) }
    }
    property var tipAt: null           // the title under the pointer, and what to say about it
    property string tip: ""
    function point(item: var, text: string): void { tipAt = item; if (item) tip = text }
    signal unfolded(var item)          // something opened further down: scroll until it can be seen
    property string wanted: ""         // the setting to scroll to
    function reveal(name: string, title: string): void { wanted = ""; show(name); wanted = title }
    function toggle(name: string): void { if (open && page === name && Hyprland.activeToplevel === Windows.ours("settings")) open = false; else show(name) }
}
