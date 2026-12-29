import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.common
import qs.drop

BarItem {
    id: root
    active: Drops.name === "bluetooth"
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    shown: adapter !== null
    glyph: !on ? Theme.ic.bt_off ?? "" : Bluetooth.devices.values.some(d => d.connected) ? Theme.ic.bt_connected ?? "" : Theme.ic.bt ?? ""
    glyphColor: on ? Theme.accent : Theme.muted
    onClicked: Drops.toggle("bluetooth", root, root.QsWindow.window.screen)
}
