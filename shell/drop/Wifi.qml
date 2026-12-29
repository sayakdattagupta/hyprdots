import QtQuick
import Quickshell.Networking
import qs.common

Column {
    id: root
    width: 460
    property bool heading: true
    property int few: 9            // so many are shown at first
    readonly property var card: Nets.card
    readonly property bool on: Networking.wifiEnabled
    property string open: ""       // the network whose options are open, "+hidden" for a new hidden one
    property var order: []         // everyone keeps their place, so nothing jumps away under the pointer
    property bool all: false
    property bool scanning: true
    Timer { interval: 6000; running: true; onTriggered: root.scanning = false }

    Component.onCompleted: { Nets.viewers++; if (card) card.scannerEnabled = true; sort() }
    Component.onDestruction: { Nets.viewers--; if (card) card.scannerEnabled = false; Nets.leave() }
    onCardChanged: if (card) card.scannerEnabled = true
    Connections { target: Nets; function onRetryChanged() { if (Nets.retry) root.open = Nets.retry } }
    Connections { target: root.card?.networks ?? null; ignoreUnknownSignals: true; function onValuesChanged() { root.sort() } }

    // several access points can carry the same name: show the connected one, or the strongest
    function sort() {
        const best = {}
        for (const n of card?.networks.values ?? []) {
            if (!n.name) continue
            const old = best[n.name]
            if (!old || n.connected || (!old.connected && (n.known && !old.known || n.signalStrength > old.signalStrength))) best[n.name] = n
        }
        const names = Object.keys(best)
        const kept = order.filter(n => best[n.name]).map(n => best[n.name])
        const fresh = names.filter(n => !kept.some(k => k.name === n)).map(n => best[n]).sort((a, b) => b.signalStrength - a.signalStrength)
        order = [...kept, ...fresh]
    }
    readonly property var list: [...order.filter(n => n.connected), ...order.filter(n => !n.connected && n.known), ...order.filter(n => !n.connected && !n.known)]

    function isOpen(n) { return n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe }
    function company(n) { return [WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap, WifiSecurityType.Wpa3SuiteB192, WifiSecurityType.Leap, WifiSecurityType.DynamicWep].includes(n.security) }
    function toggle(name) { open = open === name ? "" : name; if (!Nets.busy) Nets.leave() }
    function pick(n) {
        if (Nets.busy) return
        if (n.connected) toggle(n.name)
        else if (n.known) Nets.up(n)
        else if (company(n)) {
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
        spacing: 6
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
            model: (root.all ? root.list : root.list.slice(0, root.few))
            Entry {
                id: entry
                required property var modelData
                readonly property string key: modelData.name
                glyph: Theme.ic["wifi_" + (modelData.signalStrength >= 0.75 ? 4 : modelData.signalStrength >= 0.5 ? 3 : modelData.signalStrength >= 0.25 ? 2 : 1)] ?? ""
                text: key
                note: Nets.busy === key ? "…" : modelData.connected ? "connected" : modelData.known ? "saved" : root.isOpen(modelData) ? "open" : ""
                chosen: modelData.connected
                more: modelData.known || modelData.connected
                open: root.open === key
                onClicked: root.pick(modelData)
                onOpened: root.toggle(key)
                Row {
                    visible: entry.more && Nets.retry !== entry.key
                    spacing: 8
                    Button { filled: true; text: entry.chosen ? "Disconnect" : "Connect"
                             onClicked: { const n = entry.modelData; root.open = ""; if (n.connected) Nets.down(n); else Nets.up(n) } }
                    Button { filled: true; text: "Forget"; onClicked: { const n = entry.modelData; root.open = ""; Nets.forget(n) } }
                }
                Loader {
                    width: parent.width
                    active: entry.open && (!entry.more || Nets.retry === entry.key)
                    visible: active
                    sourceComponent: Password { onSend: p => { const name = entry.key; root.open = ""; Nets.join(name, p, false) } }
                    onLoaded: item.grab()
                }
            }
        }
        Button { visible: root.list.length > root.few; width: parent.width; stretch: true; ink: Theme.muted; text: root.all ? "Fewer" : (root.list.length - root.few) + " more"; onClicked: root.all = !root.all }
        Column {
            width: parent.width; visible: root.open === "+hidden"; spacing: 6; topPadding: 8
            onVisibleChanged: if (visible) ssid.grab()
            Field { id: ssid; width: parent.width; hint: "Name of the hidden network"; onAccepted: hiddenPassword.grab() }
            Password { id: hiddenPassword; needed: false; onSend: p => { if (ssid.text) { root.open = ""; Nets.join(ssid.text, p, true) } } }
        }
    }
    Status { text: Nets.status || (root.on ? (root.scanning ? "Looking for networks…" : root.list.length ? "" : "No networks found") : ""); bad: Nets.bad }
    Column {
        width: parent.width; topPadding: 8; visible: root.on
        Button { width: parent.width; stretch: true; ink: Theme.fgDim; text: "Hidden network…"; onClicked: root.toggle("+hidden") }
        Button { visible: root.heading; width: parent.width; stretch: true; ink: Theme.fgDim; text: "Edit connections"; onClicked: { Drops.close(); Run.command(["nm-connection-editor"], "") } }
    }
}
