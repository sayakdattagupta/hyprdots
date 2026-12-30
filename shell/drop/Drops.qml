pragma Singleton
import QtQuick
import Quickshell

// which dropdown is open, and below what
Singleton {
    property string name: ""
    property real at: 0
    property var screen: null
    property real left: 0          // where the open one is, the notifications make room for it
    property real right: 0
    function toggle(what: string, item: var, on: var): void {
        if (name === what && screen === on) { name = ""; return }
        name = ""
        at = item.mapToItem(null, item.width / 2, 0).x
        screen = on
        name = what
    }
    function close(): void { name = "" }
}
