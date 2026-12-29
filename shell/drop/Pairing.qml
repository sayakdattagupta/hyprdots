pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.common
import qs.notifications

// connects and pairs. Lives longer than the dropdown
Singleton {
    id: root
    property var target: null      // the device being connected or disconnected
    property string goal: ""       // connect, disconnect or pair
    property string status: ""
    property bool bad: false
    property int viewers: 0
    readonly property bool watched: viewers > 0
    readonly property string busy: target?.address ?? ""

    function say(text: string, wrong: bool): void { status = text; bad = wrong; if (!watched) Notices.local("Bluetooth", text) }
    function pick(d: var): void {
        if (target) return
        target = d; bad = false
        if (d.connected) { goal = "disconnect"; status = "Disconnecting " + d.name + "…"; d.disconnect(); limit.restart() }
        else if (d.paired) { goal = "connect"; status = "Connecting to " + d.name + "…"; d.connect(); limit.restart() }
        else {
            // this needs one bluetoothctl session from finding to pairing, the script knows how
            goal = "pair"; status = "Pairing with " + d.name + "…"
            Run.job(["bluetooth", "pair", d.address, d.name], "", (ok, text) => { target = null; say(text.trim(), !ok) })
        }
    }
    function forget(d: var): void { status = "Forgot " + d.name; bad = false; d.forget() }
    function leave(): void { if (!target) { status = ""; bad = false } }
    function done(ok: bool): void {
        const name = target.name, want = goal
        limit.stop(); target = null
        if (ok) say(want === "connect" ? "Connected to " + name : "Disconnected from " + name, false)
        else say(want === "connect" ? "Could not connect to " + name + ". Is it on and in range?" : "Could not disconnect from " + name, true)
    }
    Connections {
        target: root.goal === "pair" ? null : root.target
        function onStateChanged() {
            const s = root.target.state
            if (s === BluetoothDeviceState.Connected) root.done(root.goal === "connect")
            else if (s === BluetoothDeviceState.Disconnected) root.done(root.goal === "disconnect")
        }
    }
    Timer { id: limit; interval: 20000; onTriggered: if (root.target) root.done(root.target.connected === (root.goal === "connect")) }
}
