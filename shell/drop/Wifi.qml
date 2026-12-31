import QtQuick
import Quickshell
import Quickshell.Networking
import qs.common
import qs.settings

Column {
    id: root
    width: 460
    property bool heading: true
    property int few: 6            // so many are shown at first
    readonly property var card: Nets.card
    readonly property bool on: Networking.wifiEnabled
    property string open: ""       // the network whose options are open, "+hidden" for a new hidden one
    property var best: ({})        // name: network
    property var order: []         // names. Everyone keeps their place, so nothing jumps away under the pointer
    property bool all: false
    property bool scanning: true
    Timer { id: patience; interval: 6000; running: true; onTriggered: root.scanning = false }
    property bool settling: true   // they come in one by one, so the strongest go up at first. After that nothing moves
    Timer { id: calm; interval: 1200; running: true; onTriggered: { root.sort(); root.settling = false } }
    onOnChanged: if (on) { scanning = settling = true; patience.restart(); calm.restart() }      // just switched on, it takes a moment to find something

    Component.onCompleted: { Nets.viewers++; sort() }
    Component.onDestruction: { Nets.viewers--; if (!Nets.watched) Nets.leave() }
    onCardChanged: sort()
    Connections { target: Nets; function onRetryChanged() { if (Nets.retry) root.open = Nets.retry } }
    Connections { target: root.card?.networks ?? null; ignoreUnknownSignals: true; function onValuesChanged() { root.sort() } }

    // several access points can carry the same name: show the connected one, or the strongest
    function sort() {
        const found = {}
        for (const n of card?.networks.values ?? []) {
            if (!n.name) continue
            const old = found[n.name]
            if (!old || n.connected || (!old.connected && (n.known && !old.known || n.signalStrength > old.signalStrength))) found[n.name] = n
        }
        const kept = settling ? [] : order.filter(n => found[n])
        const fresh = Object.keys(found).filter(n => !kept.includes(n)).sort((a, b) => found[b].signalStrength - found[a].signalStrength || (a < b ? -1 : 1))
        best = found; order = [...kept, ...fresh]
    }
    function rank(name) { const n = best[name]; return n?.connected ? 0 : n?.known ? 1 : 2 }
    readonly property var list: [0, 1, 2].reduce((all, r) => [...all, ...order.filter(n => rank(n) === r)], [])

    function isOpen(n) { return n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe }
    function company(n) { return [WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap].includes(n?.security) }
    function rare(n) { return [WifiSecurityType.Wpa3SuiteB192, WifiSecurityType.Leap, WifiSecurityType.DynamicWep].includes(n?.security) }     // only in the editor
    function toggle(name) { open = open === name ? "" : name; if (!Nets.busy) Nets.leave() }
    function pick(n) {
        if (Nets.busy) return
        if (n.connected) toggle(n.name)
        else if (n.known) Nets.up(n)
        else if (rare(n)) {
            Drops.close()
            Run.command(["nm-connection-editor", "--create", "--type=802-11-wireless"], "")
        } else if (isOpen(n)) Nets.join(n.name, "", false)
        else toggle(n.name)
    }

    component Password: Column {
        id: form
        property string network: ""
        property bool needed: true
        signal send(string password)
        width: parent?.width ?? 0
        spacing: 8
        function grab() { secret.grab() }
        Field { id: secret; width: parent.width; hidden: !show.shown; hint: form.needed ? "Password" : "Password, empty if open"; onAccepted: form.go() }
        function go() { if (secret.text || !needed) { const p = secret.text; secret.text = ""; send(p) } }
        Row {
            spacing: 8
            Button { text: "Connect"; filled: true; onClicked: form.go() }
            Button { id: show; property bool shown: false; text: shown ? "Hide" : "Show"; filled: true; onClicked: shown = !shown }
        }
    }

    Head { visible: root.heading; text: "Wi-Fi"; hasSwitch: true; on: root.on; onToggled: on => Networking.wifiEnabled = on }
    Column {
        width: parent.width
        visible: root.on
        Repeater {
            model: ScriptModel { values: root.all ? root.list : root.list.slice(0, root.few) }    // by name, so what is being typed stays when others come and go
            Entry {
                id: entry
                required property string modelData
                readonly property string key: modelData
                readonly property var net: root.best[key] ?? null
                readonly property real signal: net?.signalStrength ?? 0
                glyph: Theme.ic["wifi_" + (signal >= 0.75 ? 4 : signal >= 0.5 ? 3 : signal >= 0.25 ? 2 : 1)] ?? ""
                text: key
                note: Nets.busy === key ? "…" : !net ? "" : net.connected ? (Portal.needed ? "login needed" : Portal.offline ? "no internet" : "connected") : net.known ? "saved" : root.isOpen(net) ? "open" : ""
                chosen: net?.connected ?? false
                more: (net?.known ?? false) || chosen
                open: root.open === key
                onClicked: if (net) root.pick(net)
                onOpened: root.toggle(key)
                Row {
                    visible: entry.more && Nets.retry !== entry.key
                    spacing: 8
                    Button { filled: true; text: entry.chosen ? "Disconnect" : "Connect"
                             onClicked: { const n = entry.net; root.open = ""; if (n.connected) Nets.down(n); else Nets.up(n) } }
                    Button { filled: true; text: "Options"; onClicked: { const name = entry.key; root.open = ""; Drops.close(); NetState.options(name) } }
                    SureButton { label: "Forget"; onConfirmed: { const n = entry.net; root.open = ""; Nets.forget(n) } }
                }
                Loader {
                    width: parent.width
                    readonly property bool company: root.company(entry.net)
                    active: entry.open && (!entry.more || Nets.retry === entry.key)
                    visible: active
                    sourceComponent: company ? login : secret
                    Component { id: login; CompanyForm { network: entry.key; onConnected: root.open = "" } }
                    Component { id: secret; Password { onSend: p => { const name = entry.key; root.open = ""; Nets.join(name, p, false) } } }
                    onLoaded: item.grab()
                }
            }
        }
        Button { visible: root.list.length > root.few; width: parent.width; stretch: true; ink: Theme.muted; text: root.all ? "Fewer" : (root.list.length - root.few) + " more"; onClicked: root.all = !root.all }
        Column {
            width: parent.width; visible: root.open === "+hidden"; spacing: 8; topPadding: 8
            onVisibleChanged: if (visible) ssid.grab()
            Field { id: ssid; width: parent.width; hint: "Name of the hidden network"; onAccepted: hiddenPassword.grab() }
            Password { id: hiddenPassword; needed: false; onSend: p => { if (ssid.text) { root.open = ""; Nets.join(ssid.text, p, true) } } }
        }
    }
    Item { visible: loginButton.visible; width: 1; height: 8 }
    Button { id: loginButton; visible: root.on && Portal.needed; width: parent.width; stretch: true; filled: true; color: Theme.accent; ink: Theme.onAccent; text: "Log in to " + Portal.name; onClicked: { if (root.heading) Drops.close(); Portal.log() } }
    Status { text: Nets.status || (root.on ? (root.scanning ? "Looking for networks…" : root.list.length ? "" : "No networks found") : ""); bad: Nets.bad }
    Column {
        width: parent.width; topPadding: 8; visible: root.on
        Button { width: parent.width; stretch: true; ink: Theme.fgDim; text: "Hidden network…"; onClicked: root.toggle("+hidden") }
        Button { visible: root.heading; width: parent.width; stretch: true; ink: Theme.fgDim; text: "Wi-Fi settings"; onClicked: { Drops.close(); Settings.show("Wi-Fi") } }
        Button { visible: root.heading; width: parent.width; stretch: true; ink: Theme.fgDim; text: "Edit connections"; onClicked: { Drops.close(); Run.command(["nm-connection-editor"], "") } }
    }
}
