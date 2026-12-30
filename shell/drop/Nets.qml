pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking
import qs.common
import qs.notifications

// joins networks. Lives longer than the dropdown, so the answer is not lost when that is closed
Singleton {
    id: root
    readonly property var card: Networking.devices.values.find(d => d.type === DeviceType.Wifi && d.name !== "ap0")   // ap0: the hotspot, see bin/sharing
        ?? null
    property string busy: ""       // name of the network that is being changed
    property string status: ""
    property bool bad: false
    property string retry: ""      // asked for its password again
    property int viewers: 0        // places that show the status, without any it becomes a notification
    readonly property bool watched: viewers > 0

    // the card looks for networks while somebody shows the list, the bar and the settings can do that at once
    readonly property bool search: watched && Networking.wifiEnabled
    onSearchChanged: seek()
    onCardChanged: seek()
    function seek(): void { if (card && card.scannerEnabled !== search) card.scannerEnabled = search }

    function say(text: string, wrong: bool): void {
        status = text; bad = wrong
        if (!watched) Notices.local("Wi-Fi", text)
    }
    function start(name: string, text: string): void { busy = name; status = text; bad = false; retry = "" }
    function finish(ok: bool, text: string, name: string): void {
        bad = !ok
        busy = ""
        if (!ok && /Wrong password|too short/.test(text)) retry = name
        say(text.trim(), !ok)
    }
    function join(name: string, password: string, hidden: bool): void {
        if (busy) return
        start(name, "Connecting to " + name + "…")
        Run.job(["wifi", "join", name, ...(hidden ? ["hidden"] : [])], password, (ok, text) => finish(ok, text, hidden ? "+hidden" : name))
    }
    function company(login: var): void {
        if (busy) return
        start(login.name, "Connecting to " + login.name + "…")
        Run.job(["wifi", "company"], JSON.stringify(login), (ok, text) => finish(ok, text, ""))
    }
    function up(network: var): void {
        if (busy) return
        const name = network.name
        start(name, "Connecting to " + name + "…")
        Run.job(["wifi", "up", name], "", (ok, text) => finish(ok, text, name))
    }
    function down(network: var): void { status = ""; network.disconnect() }
    function forget(network: var): void { status = "Forgot " + network.name; bad = false; network.forget() }
    function leave(): void { if (!busy) { status = ""; bad = false } retry = "" }
}
