import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking
import qs.common
import qs.drop

// Wi-Fi, Bluetooth, DNS, VPN and firewall. bin/network does the work
Page {
    id: page
    name: "Network"
    readonly property bool wanted: visible
    property var s: ({})
    property string busy: ""        // what is being changed right now
    property var errors: ({})       // by card, shown where the button was pressed
    readonly property var net: s.net ?? null
    readonly property var wall: s.firewall ?? ({})

    property bool loading: false
    function load(): void {
        if (loading) return
        loading = true
        Run.job(["network", "json"], "", (ok, text) => { loading = false; if (ok) try { s = JSON.parse(text) } catch (e) {} })
    }
    onWantedChanged: if (wanted) load()
    Component.onCompleted: if (wanted) load()
    function run(card: string, what: string, words: var, input: string, then: var): void {
        if (busy) return
        busy = what; errors = Object.assign({}, errors, { [card]: "" })
        Run.job(["network", ...words], input, (ok, text) => {
            busy = ""
            if (!ok) errors = Object.assign({}, errors, { [card]: text.trim() })
            else if (then) then()
            load()
        })
    }
    // connections also change without us
    Process {
        command: ["nmcli", "monitor"]
        running: page.wanted
        stdout: SplitParser { onRead: () => soon.restart() }
    }
    Timer { id: soon; interval: 600; onTriggered: if (!page.busy) page.load() }

    component Wrong: Label { property string card; visible: text !== ""; width: parent?.width ?? 0; wrapMode: Text.Wrap; text: page.errors[card] ?? ""; color: Theme.urgent; font.pixelSize: Theme.smallPx }
    component Hint: Label { width: parent?.width ?? 0; wrapMode: Text.Wrap; color: Theme.fgDim; font.pixelSize: Theme.smallPx }

    // --- this connection
    Setting {
        title: page.net?.name ?? "Not connected"; words: "connection ip address router status lan ethernet"
        about: page.net ? [page.net.address?.replace(/\/.*/, ""), page.net.router ? "router " + page.net.router : "", "DNS " + (page.net.used || "none").split(" ").slice(0, 2).join(", ")].filter(t => t).join("  ·  ") : "No network"
        Button { filled: true; text: "Edit connections"; onClicked: Run.command(["nm-connection-editor"], "") }
    }
    // --- Wi-Fi and Bluetooth, the same lists as in the bar. They only exist while they can be seen, because they search
    Setting {
        title: "Wi-Fi"; words: "wireless network password join hidden forget"; available: !!Nets.card
        Toggle { on: Networking.wifiEnabled; onToggled: on => Networking.wifiEnabled = on }
        below: Loader { width: parent.width; active: page.wanted && Networking.wifiEnabled; visible: active; sourceComponent: Wifi { heading: false; few: 5; width: parent?.width ?? 0 } }
    }
    Setting {
        id: bt
        title: "Bluetooth"; words: "headphones earbuds pair device wireless"; available: !!Bluetooth.defaultAdapter
        readonly property bool on: Bluetooth.defaultAdapter?.enabled ?? false
        property bool look: false
        Button { visible: bt.on; filled: true; text: bt.look ? "Stop looking" : "Find new devices"; onClicked: bt.look = !bt.look }
        Toggle { on: bt.on; onToggled: on => buds.item ? buds.item.power(on) : Bluetooth.defaultAdapter.enabled = on }
        below: Loader { id: buds; width: parent.width; active: page.wanted; visible: bt.on || Pairing.status !== ""; sourceComponent: Buds { heading: false; look: bt.look; width: parent?.width ?? 0 }
                        onActiveChanged: if (!active) bt.look = false }
    }

    // --- firewall
    readonly property var known: ({ "ssh": "Remote login (SSH)", "mdns": "Being found by devices nearby", "samba-client": "Windows shares", "samba": "Sharing folders with Windows", "kdeconnect": "KDE Connect",
                                    "http": "Web server", "https": "Web server (https)", "ipp-client": "Printers", "steam-streaming": "Steam streaming", "syncthing": "Syncthing", "minecraft": "Minecraft" })
    Setting {
        id: fire
        title: "Firewall"; words: "security ports protection block allow incoming public home zone"
        about: !page.wall.installed ? "Not installed. Run:  sudo pacman -S firewalld" : page.wall.on ? "On. Nothing gets in from outside, except what is listed here" : "Off. Every device on the network can try to reach this laptop"
        Button { visible: !page.wall.installed; filled: true; text: "Copy"; onClicked: Quickshell.clipboardText = "sudo pacman -S firewalld" }
        Toggle { visible: page.wall.installed ?? false; on: page.wall.on ?? false; enabled: page.busy !== "firewall"; onToggled: on => page.run("firewall", "firewall", ["firewall", on ? "on" : "off"], "", null) }
        below: [
            Wrong { card: "firewall" },
            Item {
                width: parent.width; height: 34; visible: (page.wall.on ?? false) && !!page.net
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Label { text: "This network" }
                    Hint { width: 440; text: page.wall.zone === "home" ? "Devices you trust, they can find this laptop" : "Cafés, hotels, everywhere else" }
                }
                Choices { anchors { right: parent.right; verticalCenter: parent.verticalCenter } options: [{ value: "public", text: "Public" }, { value: "home", text: "Home" }]; value: page.wall.zone
                          onChosen: v => page.run("firewall", "place", ["place", v], "", null) }
            },
            Column {
                width: parent.width; visible: page.wall.on ?? false; topPadding: 6; spacing: 2
                Hint { text: "Let in on " + (page.wall.zone === "home" ? "home networks" : "public networks") + (rules.count ? "" : ": nothing") }
                Repeater {
                    id: rules
                    model: (page.wall.allowed ?? []).filter(r => r !== "dhcpv6-client")   // part of getting an address
                    Item {
                        required property string modelData
                        width: parent.width; height: 30
                        Label { height: parent.height; text: page.known[modelData] ?? modelData }
                        Button { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: page.busy === "rule:" + modelData ? "…" : "Remove"; ink: Theme.fgDim
                                 onClicked: page.run("firewall", "rule:" + modelData, ["refuse", modelData], "", null) }
                    }
                }
                Row {
                    spacing: 8; topPadding: 4
                    Field { id: port; width: 260; hint: "8080/tcp or kdeconnect"; onAccepted: add.clicked() }
                    Button { id: add; filled: true; anchors.verticalCenter: port.verticalCenter; text: page.busy === "add" ? "…" : "Let in"
                             onClicked: { const t = port.text.trim().toLowerCase(); if (t) page.run("firewall", "add", ["allow", t], "", () => port.text = "") } }
                }
            }
        ]
    }

    // --- DNS
    readonly property var services: [
        { id: "auto", name: "Automatic", about: "What the network says, usually your provider" },
        { id: "cloudflare", name: "Cloudflare", about: "1.1.1.1, fast, keeps no logs that identify you" },
        { id: "quad9", name: "Quad9", about: "9.9.9.9, blocks known malware sites" },
        { id: "adguard", name: "AdGuard", about: "Blocks ads and trackers in every program" },
        { id: "google", name: "Google", about: "8.8.8.8" },
        { id: "own", name: "Own", about: "Your own server, for example a Pi-hole" }]
    Setting {
        id: dns
        title: "DNS"; words: "name server cloudflare quad9 google adguard ads privacy encrypted tls custom pihole"; available: !!page.net
        property string picked: ""      // "own" was clicked and still needs an address
        property bool all: false
        readonly property string now: picked || (page.net?.provider ?? "auto")
        about: "Finds the address behind a name. " + (page.services.find(o => o.id === now)?.about ?? "")
        function use(id, addresses) { page.run("dns", "dns:" + id, id === "own" ? ["dns", "own", addresses, ...(all ? ["all"] : [])] : ["dns", id, ...(all ? ["all"] : [])], "", () => dns.picked = "") }
        below: [
            Flow {
                width: parent.width; spacing: 8
                Repeater {
                    model: page.services
                    Button {
                        required property var modelData
                        readonly property bool on: dns.now === modelData.id
                        filled: true; text: modelData.name + (page.busy === "dns:" + modelData.id ? " …" : "")
                        color: on ? Theme.accent : Theme.alpha(Theme.overlay, 0.45); ink: on ? Theme.onAccent : Theme.fg
                        onClicked: if (modelData.id === "own") { dns.picked = "own"; own.grab() } else { dns.picked = ""; dns.use(modelData.id, "") }
                    }
                }
            },
            Row {
                spacing: 8; visible: dns.now === "own"
                Field { id: own; width: 360; hint: "9.9.9.9, more with a space between"; text: page.net?.provider === "own" ? page.net.own : ""; onAccepted: useOwn.clicked() }
                Button { id: useOwn; filled: true; anchors.verticalCenter: own.verticalCenter; text: "Use"; onClicked: if (own.text.trim()) dns.use("own", own.text.trim()) }
            },
            Wrong { card: "dns" },
            Item {
                width: parent.width; height: 30
                Label { height: parent.height; text: "For all saved networks, not only this one" }
                Toggle { anchors { right: parent.right; verticalCenter: parent.verticalCenter } on: dns.all; onToggled: on => { dns.all = on; if (on && page.net.provider !== "own") dns.use(page.net.provider, "") } }
            },
            Item {
                width: parent.width; height: words.height + 6
                Column {
                    id: words
                    width: parent.width - 90
                    Label { text: "Encrypted" }
                    Hint { text: !page.s.resolved ? "Needs systemd-resolved. Switching it on asks for your password once"
                                 : ["auto", "own"].includes(page.net?.provider) ? "Choose one of the services above first" : "Nobody on the way can see or change which sites you look up" }
                }
                Toggle { anchors { right: parent.right; verticalCenter: parent.verticalCenter } on: page.s.encrypted ?? false; enabled: !page.busy && (on || !["auto", "own"].includes(page.net?.provider))
                         onToggled: on => page.run("dns", "encrypt", ["encrypt", on ? (page.s.resolved ? "on" : "setup") : "off"], "", null) }
            }
        ]
    }

    // --- VPN
    readonly property var files: (s.files ?? []).filter(f => !(s.vpns ?? []).some(v => v.name === f.replace(/^.*\//, "").replace(/\.[^.]*$/, "")))
    Setting {
        id: vpn
        title: "VPN"; words: "wireguard openvpn tunnel import proton mullvad privacy"
        about: (page.s.vpns ?? []).length ? "" : "Get a WireGuard or OpenVPN file from your provider, work or home router, and add it here"
        property string open: ""
        below: [
            Column {
                width: parent.width
                Repeater {
                    model: page.s.vpns ?? []
                    Entry {
                        id: tunnel
                        required property var modelData
                        glyph: Theme.ic.vpn ?? ""
                        text: modelData.name
                        note: page.busy === "vpn:" + modelData.uuid ? "…" : modelData.on ? "connected" : modelData.type === "vpn" ? "OpenVPN" : "WireGuard"
                        chosen: modelData.on; more: true; open: vpn.open === modelData.uuid
                        onClicked: page.run("vpn", "vpn:" + modelData.uuid, ["vpn", modelData.on ? "down" : "up", modelData.uuid], "", null)
                        onOpened: { sure = false; vpn.open = open ? "" : modelData.uuid }
                        property bool sure: false
                        Row {
                            spacing: 8
                            Button { filled: true; text: tunnel.chosen ? "Disconnect" : "Connect"; onClicked: tunnel.clicked() }
                            Button { filled: true; visible: tunnel.modelData.type === "wireguard"; text: tunnel.modelData.auto ? "Always on: yes" : "Always on: no"
                                     onClicked: page.run("vpn", "vpn", ["vpn", tunnel.modelData.auto ? "manual" : "auto", tunnel.modelData.uuid], "", null) }
                            Button { filled: true; text: tunnel.sure ? "Really delete?" : "Delete"; ink: tunnel.sure ? Theme.urgent : Theme.fg
                                     onClicked: if (!tunnel.sure) tunnel.sure = true; else page.run("vpn", "vpn", ["vpn", "delete", tunnel.modelData.uuid], "", null) }
                        }
                        Row {
                            visible: tunnel.modelData.type === "vpn"; spacing: 8
                            Field { id: user; width: 180; hint: "User name"; text: tunnel.modelData.user; onAccepted: pass.grab() }
                            Field { id: pass; width: 180; hint: "Password"; hidden: true; onAccepted: login.clicked() }
                            Button { id: login; filled: true; anchors.verticalCenter: pass.verticalCenter; text: "Log in"
                                     onClicked: { const p = pass.text; pass.text = ""; page.run("vpn", "vpn:" + tunnel.modelData.uuid, ["vpn", "login", tunnel.modelData.uuid, user.text], p, null) } }
                        }
                    }
                }
            },
            Wrong { card: "vpn" },
            Hint { visible: page.files.length > 0; text: "Found in your folders" },
            Column {
                width: parent.width
                Repeater {
                    model: page.files
                    Item {
                        required property string modelData
                        width: parent.width; height: 30
                        Label { width: parent.width - 90; height: parent.height; text: modelData.replace(/^\/home\/[^\/]+/, "~"); elide: Text.ElideMiddle }
                        Button { anchors { right: parent.right; verticalCenter: parent.verticalCenter } filled: true; text: page.busy === "file:" + modelData ? "…" : "Add"; onClicked: page.run("vpn", "file:" + modelData, ["vpn", "import", modelData], "", null) }
                    }
                }
            },
            Row {
                spacing: 8
                Field { id: path; width: 360; hint: "~/Downloads/file.conf or .ovpn"; onAccepted: addFile.clicked() }
                Button { id: addFile; filled: true; anchors.verticalCenter: path.verticalCenter; text: "Add"; onClicked: { const t = path.text.trim(); if (t) page.run("vpn", "file", ["vpn", "import", t], "", () => path.text = "") } }
            }
        ]
    }
}
