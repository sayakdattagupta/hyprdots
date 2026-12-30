pragma Singleton
import QtQuick
import Quickshell

// which dropdown is open, and below what
Singleton {
    property string name: ""
    onNameChanged: if (name) bar = ""
    property real at: 0
    property var screen: null
    property real left: 0          // where the open one is, the notifications make room for it
    property real right: 0
    // the bar with the keyboard: the name of its screen while it is in use, and where to go back to from a dropdown
    property string bar: ""
    property string back: ""
    function leave(then: var): void { const from = bar; bar = ""; then(); back = name ? from : "" }
    function toggle(what: string, item: var, on: var): void {
        back = ""
        if (name === what && screen === on) { name = ""; return }
        name = ""
        at = item.mapToItem(null, item.width / 2, 0).x
        screen = on
        name = what
    }
    function close(): void { name = ""; back = "" }
    function goBack(): void { const to = back; close(); bar = to }
}
