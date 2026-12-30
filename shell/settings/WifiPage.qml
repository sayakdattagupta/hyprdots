import QtQuick
import Quickshell
import Quickshell.Networking
import qs.common
import qs.drop

// the connection, the same list as in the bar, and the options of saved networks. Everything rarer is in NetworkManager's own editor
Page {
    id: page
    name: "Wi-Fi"
    Seen { on: page.visible }
    component Wrong: Label { property string card; visible: text !== ""; width: parent?.width ?? 0; wrapMode: Text.Wrap; text: NetState.errors[card] ?? ""; color: Theme.urgent; font.pixelSize: Theme.smallPx; onTextChanged: if (text) Settings.unfolded(this) }

    Setting {
        readonly property var net: NetState.net
        title: net?.name ?? "Not connected"; words: "connection ip address router status lan ethernet edit connections"
        about: net ? [net.address?.replace(/\/.*/, ""), net.router ? "router " + net.router : "", "DNS " + (net.used || "none").split(" ").slice(0, 2).join(", ")].filter(t => t).join("   ") : ""
        Button { filled: true; text: "Edit connections"; onClicked: Run.command(["nm-connection-editor"], "") }
    }
    Setting {
        title: "Wi-Fi"; words: "wireless network password join hidden forget"; available: !!Nets.card
        Toggle { on: Networking.wifiEnabled; onToggled: on => Networking.wifiEnabled = on }
        // only there while it can be seen, because it searches
        below: Loader { width: parent.width; active: page.visible && Networking.wifiEnabled; visible: active; sourceComponent: Wifi { heading: false; width: parent?.width ?? 0 } }
    }
    Setting {
        title: "Saved networks"; words: "captive portal login page hostel hotel company eduroam user name certificate known forget password show qr code share phone automatic connect priority prefer fixed static ip address"; available: NetState.saved.length > 0
        below: Column {
            width: parent.width
            Repeater {
                model: ScriptModel { values: NetState.saved.map(n => n.uuid) }     // by uuid, so what is being typed stays
                Entry {
                    id: entry
                    required property string modelData
                    readonly property string key: modelData
                    readonly property var net: NetState.saved.find(n => n.uuid === key) ?? ({})
                    function run(words, then) { const id = key; NetState.run("saved:" + id, id, ["wifi", words[0], id, ...words.slice(1)], "", then ?? null) }
                    glyph: Theme.ic.wifi ?? ""
                    text: net.name ?? ""
                    note: NetState.busy === key ? "…" : net.on ? "connected" : ""
                    chosen: net.on ?? false; more: true; open: NetState.opened === key
                    onClicked: opened()
                    onOpened: NetState.opened = open ? "" : key
                    Loader {
                        width: parent.width; active: entry.open; visible: active
                        sourceComponent: Column {
                            id: options
                            Component.onCompleted: Settings.unfolded(entry)
                            width: parent?.width ?? 0
                            property string secret: ""        // the password, only after asking for it
                            property var code: []
                            property bool fixing: false       // "Fixed" was chosen and still needs its address
                            readonly property bool fixed: fixing || (entry.net.fixed ?? false)
                            readonly property bool typed: address.text !== options.short(entry.net.address) || router.text !== (entry.net.router ?? "")
                            function short(address) { return (address ?? "").replace(/\/24$/, "") }    // the usual size of a network, nobody writes it
                            function save() { entry.run(["address", address.text, router.text], () => options.fixing = false) }

                            FormLine { text: "Connect automatically"; Toggle { on: entry.net.auto ?? false; enabled: !NetState.busy; onToggled: on => entry.run(["auto", on ? "on" : "off"]) } }
                            FormLine { text: "Prefer over other networks"; visible: entry.net.auto ?? false; Toggle { on: entry.net.prefer ?? false; enabled: !NetState.busy; onToggled: on => entry.run(["prefer", on ? "on" : "off"]) } }
                            FormLine {
                                text: "Password"; visible: entry.net.kind === "password"
                                Label { visible: options.secret !== ""; height: 28; width: Math.min(implicitWidth, 260); elide: Text.ElideRight; text: options.secret; textFormat: Text.PlainText }
                                Button { filled: true; text: options.secret ? "Hide" : "Show"
                                         onClicked: if (options.secret) options.secret = ""; else entry.run(["password"], text => options.secret = text.replace(/\n$/, "")) }
                                Button { id: copy; property bool done: false; filled: true; text: done ? "Copied" : "Copy"; onClicked: entry.run(["copy"], () => { copy.done = true; fresh.restart() })
                                         Timer { id: fresh; interval: 1500; onTriggered: copy.done = false } }
                            }
                            FormLine { text: "Login"; visible: entry.net.kind === "company"
                                       Label { height: 28; width: Math.min(implicitWidth, 300); elide: Text.ElideMiddle; text: entry.net.user ?? ""; textFormat: Text.PlainText }
                                       Button { filled: true; text: again.active ? "Cancel" : "Change"; onClicked: again.active = !again.active } }
                            Loader { id: again; width: parent.width; active: false; visible: active; onLoaded: { item.grab(); Settings.unfolded(end) }
                                     sourceComponent: CompanyForm { network: entry.net.name; uuid: entry.key; user: entry.net.user ?? ""; onConnected: again.active = false } }
                            Label { visible: again.active && text !== ""; width: parent.width; wrapMode: Text.Wrap; text: Nets.status; color: Nets.bad ? Theme.urgent : Theme.fgDim; font.pixelSize: Theme.smallPx }
                            FormLine {
                                text: "Login page"; visible: entry.net.kind !== "company"
                                Field { id: portal; width: 220; implicitHeight: 30; hint: "Automatic"; text: Portal.pages[entry.net.name] ?? ""; onAccepted: save.clicked() }
                                Button { id: save; filled: true; visible: portal.text.trim() !== (Portal.pages[entry.net.name] ?? ""); text: "Save"
                                         onClicked: { const page = Portal.keep(entry.net.name, portal.text); if (page || !portal.text.trim()) portal.text = page; else portal.input.selectAll() } }
                                Button { filled: true; visible: entry.net.on ?? false; text: "Open"; onClicked: Portal.log() }
                            }
                            FormLine {
                                text: "Share"; visible: entry.net.kind !== "company"
                                Button { filled: true; text: options.code.length ? "Hide QR code" : "Show QR code"
                                         onClicked: if (options.code.length) options.code = []; else entry.run(["code"], text => options.code = text.trim().split("\n")) }
                            }
                            QrCode { rows: options.code; anchors.right: parent.right }
                            FormLine {
                                id: choice; readonly property bool on: options.fixed      // "options" means the list of choices inside of it
                                text: "IP address"
                                Choices { options: [{ value: false, text: "Automatic" }, { value: true, text: "Fixed" }]; value: choice.on; enabled: !NetState.busy
                                          onChosen: v => { if (v) { options.fixing = true; address.grab(); Settings.unfolded(end) } else if (entry.net.fixed) entry.run(["address", "auto"], () => options.fixing = false); else options.fixing = false } }
                            }
                            // it begins with the address it has right now
                            FormLine { text: "Address"; visible: options.fixed; Field { id: address; width: 220; implicitHeight: 30; hint: "192.168.1.50"; Component.onCompleted: text = options.short(entry.net.address || entry.net.now); onAccepted: router.grab() } }
                            FormLine { text: "Router"; visible: options.fixed; Field { id: router; width: 220; implicitHeight: 30; hint: "192.168.1.1"; Component.onCompleted: text = entry.net.router || (entry.net.via ?? ""); onAccepted: options.save() } }
                            FormLine { visible: options.fixed && options.typed; Button { filled: true; color: Theme.accent; ink: Theme.onAccent; enabled: !NetState.busy; text: NetState.busy === entry.key ? "Checking…" : "Save"; onClicked: options.save() } }
                            Wrong { card: "saved:" + entry.key; topPadding: 4; bottomPadding: 4 }
                            Row {
                                id: end; spacing: 8; topPadding: 6
                                Button { filled: true; text: "All options"; onClicked: Run.command(["nm-connection-editor", "--edit=" + entry.key], "") }
                                SureButton { label: "Forget"; onConfirmed: { const e = entry; NetState.opened = ""; e.run(["forget"]) } }
                            }
                        }
                    }
                }
            }
        }
    }
}
