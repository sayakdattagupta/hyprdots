import QtQuick
import Quickshell
import Quickshell.Networking
import qs.common
import qs.drop

BarItem {
    id: root
    active: Drops.name === "wifi"
    readonly property var card: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var network: card?.networks.values.find(n => n.connected) ?? null
    readonly property string name: network?.name ?? ""
    shown: card !== null

    glyph: network ? Theme.ic.wifi ?? "" : Theme.ic.wifi_off ?? ""
    glyphColor: network ? Theme.accent : Theme.muted
    text: network ? (name.length > 10 ? name.slice(0, 10) + ".." : name) : "offline"
    textColor: network ? Theme.fg : Theme.muted
    onClicked: Drops.toggle("wifi", root, root.QsWindow.window.screen)
}
