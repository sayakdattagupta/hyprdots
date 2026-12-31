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
        { name: "System", icon: "overview", pages: ["Overview", "Disk space", "Drives", "Date and time"] },
        { name: "Network", icon: "network", pages: ["Wi-Fi", "Hotspot and tethering", "Firewall and VPN"] },
        { name: "Devices", icon: "devices", pages: ["Connected", "Bluetooth", "Phone", "Printing", "Scanning", "Webcam"] },
        { name: "Screen", icon: "screen", pages: ["Screen"] }, { name: "Sound", icon: "sound", pages: ["Sound"] },
        { name: "History", icon: "history", pages: ["Notifications", "Clipboard", "Do not disturb"] },
        { name: "Programs", icon: "programs", pages: ["Default programs", "Startup"] },
        { name: "Appearance", icon: "theme", pages: ["Wallpaper and colours", "Look", "Fonts", "Animations"] },
        { name: "Controls", icon: "keys", pages: ["Keybinds", "Keyboard", "Mouse and touchpad", "Gestures"] },
        { name: "Performance", icon: "memory", pages: ["Monitor", "Power and fans", "Graphics memory"] },
        { name: "Battery", icon: "power", pages: ["Battery", "Sleep and lid"] },
        { name: "Maintenance", icon: "updates", pages: ["Updates", "Past updates", "Restore points", "Backup"] }]
    // what they were called before, for links and habits
    readonly property var former: ({ "Theme": "Wallpaper and colours", "Pointer": "Mouse and touchpad", "Sharing": "Hotspot and tethering", "Security": "Firewall and VPN", "Usage": "Disk space", "Storage": "Disk space", "Power": "Power and fans" })
    readonly property var group: groups.find(g => g.pages.includes(page)) ?? groups[0]
    function there(asked: string): string { const name = former[asked] ?? asked; return groups.some(g => g.pages.includes(name)) ? name : groups.find(g => g.name === name)?.pages[0] ?? "" }   // a topic opens its first page
    function show(name: string): void {
        page = there(name) || page
        if (open) Windows.bring(Windows.ours("settings"))   // hidden, or on another workspace
        open = true
    }
    IpcHandler {   // for the launcher: qs ipc call settings open Scanning
        target: "settings"
        function open(name: string): void { if (root.there(name)) root.show(name) }
        function spills(): string { root.measured = ""; root.measure(); return root.measured }     // see SettingsWindow
    }
    property var tipAt: null           // the title under the pointer, and what to say about it
    property string tip: ""
    function point(item: var, text: string): void { tipAt = item; if (item) tip = text }
    signal measure()
    property string measured: ""
    signal unfolded(var item)          // something opened further down: scroll until it can be seen
    property string wanted: ""         // the setting to scroll to
    function reveal(name: string, title: string): void { wanted = ""; show(name); wanted = title }
    function toggle(name: string): void { if (open && page === there(name) && Hyprland.activeToplevel === Windows.ours("settings")) open = false; else show(name) }
}
