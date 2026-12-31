import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.common
import qs.settings

Column {
    id: root
    width: 380
    property bool heading: true
    property bool look: true       // searching can disturb the sound of what is connected
    property int few: 6            // so many are shown at first
    property bool all: false
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    property string open: ""
    property bool seeking: false   // counted in Pairing, the bar and the settings can both look
    function seek(want) { if (want !== seeking) { seeking = want; Pairing.seekers += want ? 1 : -1 } }
    onLookChanged: seek(look)
    Component.onCompleted: { Pairing.viewers++; seek(look) }
    Component.onDestruction: { Pairing.viewers--; seek(false); Pairing.leave() }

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
        model: ScriptModel { values: !root.on ? [] : root.all ? root.list : root.list.slice(0, root.few) }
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
                SureButton { label: "Forget"; onConfirmed: { const d = entry.modelData; root.open = ""; Pairing.forget(d) } }
            }
        }
    }
    Button { visible: root.on && root.list.length > root.few; width: parent.width; stretch: true; ink: Theme.muted; text: root.all ? "Fewer" : (root.list.length - root.few) + " more"; onClicked: root.all = !root.all }
    Status { text: Pairing.status || (root.look && Pairing.search ? "Looking for devices…" : ""); bad: Pairing.bad }
    Item { visible: root.heading; width: 1; height: 8 }
    Button { visible: root.heading; width: parent.width; stretch: true; ink: Theme.fgDim; text: "Bluetooth settings"; onClicked: { Drops.close(); Settings.show("Bluetooth") } }
}
