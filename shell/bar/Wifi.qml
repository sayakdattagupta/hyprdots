import QtQuick
import Quickshell
import qs.common
import qs.drop
import qs.settings

BarItem {
    id: root
    active: Drops.name === "wifi"
    readonly property var card: Nets.card
    readonly property var network: card?.networks.values.find(n => n.connected) ?? null
    readonly property string name: network?.name ?? ""
    shown: card !== null

    glyph: network ? Theme.ic.wifi ?? "" : Theme.ic.wifi_off ?? ""
    glyphColor: Portal.needed ? Theme.urgent : network ? Theme.accent : Theme.muted
    text: network ? (name.length > 10 ? name.slice(0, 10) + ".." : name) : "offline"
    textColor: network ? Theme.fg : Theme.muted
    onClicked: button => button === Qt.RightButton ? Settings.show("Wi-Fi") : Drops.toggle("wifi", root, root.QsWindow.window.screen)
}
