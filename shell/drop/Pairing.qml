pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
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

    // look for new devices while a list wants it, but not while something is being paired
    property int seekers: 0
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool search: seekers > 0 && (adapter?.enabled ?? false) && !target
    onSearchChanged: if (adapter && adapter.discovering !== search) adapter.discovering = search

    function say(text: string, wrong: bool, body: var): void { status = wrong && body ? text + ". " + body : text; bad = wrong; Notices.local(text, body || "", "bluetooth") }
    function charge(d: var): string { return d?.batteryAvailable ? "Battery at " + Math.round(d.battery * 100) + "%" : "" }
    // devices that come and go by themselves. Short interruptions are not worth a message, and with Bluetooth off it is clear
    property string told: ""       // address and state of the one that say() was about
    Instantiator {
        model: Bluetooth.devices
        delegate: Timer {
            required property var modelData
            readonly property bool now: modelData.connected
            property var was: undefined      // how it is when the shell starts is no news
            interval: 1500; running: true
            onNowChanged: restart()
            onTriggered: {
                if (root.target === modelData) return restart()
                const before = was, ours = root.told === modelData.address + now
                was = now
                if (ours) root.told = ""
                if (before === undefined || before === now || ours || !modelData.paired || !root.adapter?.enabled || Notices.still) return
                Notices.local((now ? "Connected to " : "Disconnected from ") + modelData.name, now ? root.charge(modelData) : "", "bluetooth " + modelData.address)
            }
        }
    }
    function pick(d: var): void {
        if (target) return
        target = d; bad = false
        if (d.connected) { goal = "disconnect"; status = "Disconnecting " + d.name + "…"; d.disconnect(); limit.restart() }
        else if (d.paired) { goal = "connect"; status = "Connecting to " + d.name + "…"; d.connect(); limit.restart() }
        else {
            goal = "pair"; status = "Pairing with " + d.name + "…"
            pairer.command = [Run.root + "/bin/bluetooth-agent", "pair", d.address, d.name]
            pairer.running = true
        }
    }

    // --- pairing. bin/bluetooth-agent does it and says when there is a code to show or to ask for, PairWindow.qml shows it
    property var question: null    // { ask: confirm | accept | pin | number | type, name, code, typed, from: the helper that asked }
    readonly property bool incoming: question?.from === welcomer     // the other device began, not you
    readonly property bool visibleNow: welcomer.running              // others can find this laptop
    function answer(text: string): void {
        const q = question
        question = null
        if (q) q.from.write(text + "\n")
    }
    function show(on: bool): void {
        if (on) { if (adapter?.enabled) welcomer.running = true }
        else if (welcomer.running) welcomer.write("stop\n")
    }
    component Helper: Process {
        id: helper
        property bool told: false
        signal finished(bool ok, string text)
        stdinEnabled: true
        onStarted: told = false
        stdout: SplitParser {
            onRead: line => {
                let e
                try { e = JSON.parse(line) } catch (error) { return }
                if (e.ask) {
                    if (root.question && root.question.from !== helper) helper.write("no\n")
                    else root.question = { ask: e.ask, name: e.name, code: e.code ?? "", typed: e.typed ?? 0, from: helper }
                }
                if ((e.gone || e.done !== undefined) && root.question?.from === helper) root.question = null
                if (e.paired) root.say("Paired with " + e.paired, false, "")
                if (e.done !== undefined) { helper.told = true; helper.finished(e.done, e.text) }
            }
        }
        onExited: { if (root.question?.from === helper) root.question = null; if (!told) finished(false, "") }
    }
    Helper { id: pairer; onFinished: (ok, text) => { root.target = null; root.say(text || "That did not work", !ok, "") } }
    Helper { id: welcomer; command: [Run.root + "/bin/bluetooth-agent", "visible"]; onFinished: (ok, text) => { if (text) root.say(text, !ok, "") } }

    function forget(d: var): void { status = "Forgot " + d.name; bad = false; d.forget() }
    function leave(): void { if (viewers === 0 && !target) { status = ""; bad = false } }
    function done(ok: bool): void {
        const name = target.name, want = goal, body = want === "connect" ? charge(target) : ""
        if (ok) told = target.address + (want === "connect")
        limit.stop(); target = null
        if (ok) say(want === "connect" ? "Connected to " + name : "Disconnected from " + name, false, body)
        else say(want === "connect" ? "Could not connect to " + name : "Could not disconnect from " + name, true, want === "connect" ? "Is it on and in range?" : "")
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
