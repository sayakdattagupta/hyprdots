import QtQuick
import Quickshell
import qs.common
import qs.drop

// firewall, DNS and VPN. bin/network does the work
Page {
    id: page
    name: "Firewall and VPN"
    Seen { on: page.visible }
    component Hint: Label { width: parent?.width ?? 0; wrapMode: Text.Wrap; color: Theme.fgDim; font.pixelSize: Theme.smallPx }
    component Wrong: Hint { property string card; visible: text !== ""; text: NetState.errors[card] ?? ""; color: Theme.urgent }

    // --- firewall
    readonly property var known: ({ "ssh": "Remote login (SSH)", "mdns": "Being found by devices nearby", "samba-client": "Windows shares", "samba": "Sharing folders with Windows", "kdeconnect": "KDE Connect",
                                    "http": "Web server", "https": "Web server (https)", "ipp-client": "Printers", "steam-streaming": "Steam streaming", "syncthing": "Syncthing", "minecraft": "Minecraft" })
    Setting {
        id: fire
        title: "Firewall"; words: "security ports protection block allow incoming public home zone"
        about: NetState.wall.installed === false ? "Not installed. Run:  sudo pacman -S firewalld" : ""; tip: "Blocks connections from other devices, except the ones allowed here"
        Button { visible: !NetState.wall.installed; filled: true; text: "Copy"; onClicked: Quickshell.clipboardText = "sudo pacman -S firewalld" }
        Toggle { visible: NetState.wall.installed ?? false; on: NetState.wall.on ?? false; enabled: NetState.busy !== "firewall"; onToggled: on => NetState.run("firewall", "firewall", ["network", "firewall", on ? "on" : "off"], "", null) }
        below: [
            Wrong { card: "firewall" },
            Item {
                width: parent.width; height: 34; visible: (NetState.wall.on ?? false) && !!NetState.net
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Label { text: "This network" }
                }
                Choices { anchors { right: parent.right; verticalCenter: parent.verticalCenter } options: [{ value: "public", text: "Public" }, { value: "home", text: "Home" }]; value: NetState.wall.zone
                          onChosen: v => NetState.run("firewall", "place", ["network", "place", v], "", null) }
            },
            Column {
                width: parent.width; visible: NetState.wall.on ?? false; topPadding: 6; spacing: 2
                Hint { text: rules.count ? "Allowed" : "Nothing allowed" }
                Repeater {
                    id: rules
                    model: (NetState.wall.allowed ?? []).filter(r => r !== "dhcpv6-client")   // part of getting an address
                    Item {
                        required property string modelData
                        width: parent.width; height: 30
                        Label { height: parent.height; text: page.known[modelData] ?? modelData }
                        Button { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: NetState.busy === "rule:" + modelData ? "…" : "Remove"; ink: Theme.fgDim
                                 onClicked: NetState.run("firewall", "rule:" + modelData, ["network", "refuse", modelData], "", null) }
                    }
                }
                Row {
                    spacing: 8; topPadding: 4
                    Field { id: port; width: 260; hint: "Port or service"; onAccepted: add.clicked() }
                    Button { id: add; filled: true; anchors.verticalCenter: port.verticalCenter; text: NetState.busy === "add" ? "…" : "Allow"
                             onClicked: { const t = port.text.trim().toLowerCase(); if (t) NetState.run("firewall", "add", ["network", "allow", t], "", () => port.text = "") } }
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
        title: "DNS"; words: "name server cloudflare quad9 google adguard ads privacy encrypted tls custom pihole"; available: !!NetState.net
        property string picked: ""      // "own" was clicked and still needs an address
        property bool all: false
        readonly property string now: picked || (NetState.net?.provider ?? "auto")
        tip: page.services.find(o => o.id === now)?.about ?? ""
        function use(id, addresses) { NetState.run("dns", "dns:" + id, id === "own" ? ["network", "dns", "own", addresses, ...(all ? ["all"] : [])] : ["network", "dns", id, ...(all ? ["all"] : [])], "", () => dns.picked = "") }
        below: [
            Flow {
                width: parent.width; spacing: 8
                Repeater {
                    model: page.services
                    Button {
                        required property var modelData
                        readonly property bool on: dns.now === modelData.id
                        filled: true; text: modelData.name + (NetState.busy === "dns:" + modelData.id ? " …" : "")
                        color: on ? Theme.accent : Theme.alpha(Theme.overlay, 0.45); ink: on ? Theme.onAccent : Theme.fg
                        onClicked: if (modelData.id === "own") { dns.picked = "own"; own.grab() } else { dns.picked = ""; dns.use(modelData.id, "") }
                    }
                }
            },
            Row {
                spacing: 8; visible: dns.now === "own"
                Field { id: own; width: 360; hint: "Server addresses"; text: NetState.net?.provider === "own" ? NetState.net.own : ""; onAccepted: useOwn.clicked() }
                Button { id: useOwn; filled: true; anchors.verticalCenter: own.verticalCenter; text: "Use"; onClicked: if (own.text.trim()) dns.use("own", own.text.trim()) }
            },
            Wrong { card: "dns" },
            Item {
                width: parent.width; height: 30
                Label { height: parent.height; text: "Use for all networks" }
                Toggle { anchors { right: parent.right; verticalCenter: parent.verticalCenter } on: dns.all; onToggled: on => { dns.all = on; if (on && NetState.net.provider !== "own") dns.use(NetState.net.provider, "") } }
            },
            Item {
                width: parent.width; height: words.height + 6
                Column {
                    id: words
                    width: parent.width - 90
                    Label { text: "Encrypted" }
                    Hint { text: !NetState.s.resolved ? "Needs systemd-resolved. Switching it on asks for your password once"
                                 : ["auto", "own"].includes(NetState.net?.provider) ? "Choose one of the services above first" : "Nobody on the way can see or change which sites you look up" }
                }
                Toggle { anchors { right: parent.right; verticalCenter: parent.verticalCenter } on: NetState.s.encrypted ?? false; enabled: !NetState.busy && (on || !["auto", "own"].includes(NetState.net?.provider))
                         onToggled: on => NetState.run("dns", "encrypt", ["network", "encrypt", on ? (NetState.s.resolved ? "on" : "setup") : "off"], "", null) }
            }
        ]
    }

    // --- VPN
    readonly property var files: (NetState.s.files ?? []).filter(f => !(NetState.s.vpns ?? []).some(v => v.name === f.replace(/^.*\//, "").replace(/\.[^.]*$/, "")))
    Setting {
        id: vpn
        title: "VPN"; words: "wireguard openvpn tunnel import proton mullvad privacy"
        tip: "Add a WireGuard or OpenVPN file from your provider, work or router"
        property string open: ""
        below: [
            Column {
                width: parent.width
                Repeater {
                    model: NetState.s.vpns ?? []
                    Entry {
                        id: tunnel
                        required property var modelData
                        glyph: Theme.ic.vpn ?? ""
                        text: modelData.name
                        note: NetState.busy === "vpn:" + modelData.uuid ? "…" : modelData.on ? "connected" : modelData.type === "vpn" ? "OpenVPN" : "WireGuard"
                        chosen: modelData.on; more: true; open: vpn.open === modelData.uuid
                        onClicked: NetState.run("vpn", "vpn:" + modelData.uuid, ["network", "vpn", modelData.on ? "down" : "up", modelData.uuid], "", null)
                        onOpened: { sure = false; vpn.open = open ? "" : modelData.uuid }
                        property bool sure: false
                        Row {
                            spacing: 8
                            Button { filled: true; text: tunnel.chosen ? "Disconnect" : "Connect"; onClicked: tunnel.clicked() }
                            Button { filled: true; visible: tunnel.modelData.type === "wireguard"; text: tunnel.modelData.auto ? "Always on: yes" : "Always on: no"
                                     onClicked: NetState.run("vpn", "vpn", ["network", "vpn", tunnel.modelData.auto ? "manual" : "auto", tunnel.modelData.uuid], "", null) }
                            Button { filled: true; text: tunnel.sure ? "Really delete?" : "Delete"; ink: tunnel.sure ? Theme.urgent : Theme.fg
                                     onClicked: if (!tunnel.sure) tunnel.sure = true; else NetState.run("vpn", "vpn", ["network", "vpn", "delete", tunnel.modelData.uuid], "", null) }
                        }
                        Row {
                            visible: tunnel.modelData.type === "vpn"; spacing: 8
                            Field { id: user; width: 180; hint: "User name"; text: tunnel.modelData.user; onAccepted: pass.grab() }
                            Field { id: pass; width: 180; hint: "Password"; hidden: true; onAccepted: login.clicked() }
                            Button { id: login; filled: true; anchors.verticalCenter: pass.verticalCenter; text: "Log in"
                                     onClicked: { const p = pass.text; pass.text = ""; NetState.run("vpn", "vpn:" + tunnel.modelData.uuid, ["network", "vpn", "login", tunnel.modelData.uuid, user.text], p, null) } }
                        }
                    }
                }
            },
            Wrong { card: "vpn" },
            Column {
                width: parent.width
                Repeater {
                    model: page.files
                    Item {
                        required property string modelData
                        width: parent.width; height: 30
                        Label { width: parent.width - 90; height: parent.height; text: modelData.replace(/^\/home\/[^\/]+/, "~"); elide: Text.ElideMiddle }
                        Button { anchors { right: parent.right; verticalCenter: parent.verticalCenter } filled: true; text: NetState.busy === "file:" + modelData ? "…" : "Add"; onClicked: NetState.run("vpn", "file:" + modelData, ["network", "vpn", "import", modelData], "", null) }
                    }
                }
            },
            Row {
                spacing: 8
                Field { id: path; width: 360; hint: "~/Downloads/file.conf or .ovpn"; onAccepted: addFile.clicked() }
                Button { id: addFile; filled: true; anchors.verticalCenter: path.verticalCenter; text: "Add"; onClicked: { const t = path.text.trim(); if (t) NetState.run("vpn", "file", ["network", "vpn", "import", t], "", () => path.text = "") } }
            }
        ]
    }
}
