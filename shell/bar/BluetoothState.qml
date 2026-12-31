import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.common
import qs.drop
import qs.settings

BarItem {
    id: root
    active: Drops.name === "bluetooth"
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    shown: adapter !== null
    glyph: !on ? Theme.ic.bt_off ?? "" : Bluetooth.devices.values.some(d => d.connected) ? Theme.ic.bt_connected ?? "" : Theme.ic.bt ?? ""
    glyphColor: on ? Theme.accent : Theme.muted
    onClicked: button => button === Qt.RightButton ? Settings.show("Bluetooth") : Drops.toggle("bluetooth", root, root.QsWindow.window.screen)
}
