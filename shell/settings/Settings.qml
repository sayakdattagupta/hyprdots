pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

Singleton {
    id: root
    property string page: "Overview"
    property bool open: false
    function show(name: string): void {
        if (name) page = name
        // already open somewhere: bring it here
        if (open) Hyprland.dispatch('hl.dsp.focus({ window = "title:^(hyprdots settings)$" })')
        open = true
    }
    function toggle(name: string): void { if (open && page === name) open = false; else show(name) }
}
