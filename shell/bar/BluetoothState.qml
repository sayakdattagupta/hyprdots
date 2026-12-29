import QtQuick
import Quickshell.Bluetooth
import qs.common

BarItem {
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    shown: adapter !== null
    glyph: !on ? Theme.ic.bt_off ?? "" : Bluetooth.devices.values.some(d => d.connected) ? Theme.ic.bt_connected ?? "" : Theme.ic.bt ?? ""
    glyphColor: on ? Theme.accent : Theme.muted
    onClicked: Run.terminal(["bluetoothctl"], "")
}
