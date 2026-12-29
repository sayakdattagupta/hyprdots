import QtQuick
import Quickshell.Bluetooth
import qs.common

Column {
    id: root
    width: 360
    property bool heading: true
    property bool look: true       // searching can disturb the sound of what is connected
    Component.onCompleted: Pairing.viewers++
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    property string open: ""
    // look for new devices while this is open, but not while something is being paired
    readonly property bool search: on && look && !Pairing.target
    onSearchChanged: if (adapter && adapter.discovering !== search) adapter.discovering = search
    Component.onDestruction: { Pairing.viewers--; if (adapter?.discovering && Pairing.goal !== "pair") adapter.discovering = false; Pairing.leave() }

    function named(d) { return d.name && d.name.replace(/-/g, ":").toUpperCase() !== d.address.toUpperCase() }
    function rank(d) { return d.connected ? 0 : d.paired ? 1 : 2 }
    readonly property var list: Bluetooth.devices.values.filter(d => d.paired || d.connected || named(d)).map((d, i) => ({ d, i }))
        .sort((a, b) => rank(a.d) - rank(b.d) || a.i - b.i).map(x => x.d)
    function battery(d) {
        const p = Math.round(d.battery * 100)
        return (Theme.ic["bat_" + (p < 15 ? "0" : p < 40 ? "1" : p < 65 ? "2" : p < 90 ? "3" : "full")] ?? "") + "  " + p + "%"
    }
    function power(on) {
        if (on && adapter.state === BluetoothAdapterState.Blocked) Run.job(["bluetooth", "on"], "", (ok, text) => { if (!ok) Pairing.say(text, true) })
        else adapter.enabled = on
    }

    Head { visible: root.heading; text: "Bluetooth"; hasSwitch: true; on: root.on; onToggled: on => root.power(on) }
    Repeater {
        model: root.on ? root.list.slice(0, 12) : []
        Entry {
            id: entry
            required property var modelData
            glyph: Theme.ic.bt ?? ""
            text: modelData.name || modelData.address
            note: Pairing.busy === modelData.address ? "…" : modelData.connected ? (modelData.batteryAvailable ? root.battery(modelData) : "connected") : modelData.paired ? "" : "new"
            chosen: modelData.connected
            more: modelData.paired
            open: root.open === modelData.address
            onClicked: Pairing.pick(modelData)
            onOpened: root.open = open ? "" : modelData.address
            Row {
                spacing: 8
                Button { filled: true; text: entry.chosen ? "Disconnect" : "Connect"; onClicked: { root.open = ""; Pairing.pick(entry.modelData) } }
                Button { filled: true; text: "Forget"; onClicked: { const d = entry.modelData; root.open = ""; Pairing.forget(d) } }
            }
        }
    }
    Status { text: Pairing.status || (root.search ? "Looking for devices…" : ""); bad: Pairing.bad }
}
