import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// a hotspot from this laptop, and internet from a phone. bin/sharing does the work
Page {
    id: page
    name: "Sharing"
    property var s: ({})
    property string busy: ""
    property var errors: ({})
    property var code: []              // the rows of the QR code
    readonly property var spot: s.hotspot ?? ({})
    readonly property var links: s.links ?? []
    readonly property string source: spot.station || (links.find(l => l.device === spot.from)?.name ?? "")   // where the internet comes from

    function load(): void { Run.job(["sharing", "json"], "", (ok, text) => { if (ok) try { s = JSON.parse(text) } catch (e) {} }) }
    onVisibleChanged: if (visible) load(); else code = []
    Component.onCompleted: if (visible) load()
    function run(card: string, what: string, words: var, input: string, then: var): void {
        if (busy) return
        busy = what; errors = Object.assign({}, errors, { [card]: "" })
        Run.job(["sharing", ...words], input, (ok, text) => {
            busy = ""
            if (!ok) errors = Object.assign({}, errors, { [card]: text.trim() })
            else if (then) then()
            load()
        })
    }
    Process {
        command: ["nmcli", "monitor"]
        running: page.visible
        stdout: SplitParser { onRead: () => soon.restart() }
    }
    Timer { id: soon; interval: 700; onTriggered: if (!page.busy) page.load() }
    Timer { interval: 5000; repeat: true; running: page.visible && (page.spot.on ?? false); onTriggered: if (!page.busy) page.load() }   // nobody tells when a device joins

    component Hint: Label { width: parent?.width ?? 0; wrapMode: Text.Wrap; color: Theme.fgDim; font.pixelSize: Theme.smallPx }
    component Wrong: Hint { property string card; visible: text !== ""; text: page.errors[card] ?? ""; color: Theme.urgent }
    component Line: Item {
        property string text
        default property alias inside: side.data
        width: parent?.width ?? 0; height: 34
        Label { text: parent.text; height: parent.height; color: Theme.fgDim }
        Row { id: side; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8 }
    }

    // --- hotspot
    Setting {
        id: hot
        title: "Hotspot"; words: "wifi share internet tethering access point mobile phone qr code password"; available: page.spot.card ?? false
        readonly property bool lacking: (page.spot.missing ?? "") !== ""
        readonly property string command: "sudo pacman -S --needed " + (page.spot.missing ?? "")
        readonly property bool changed: ssid.text !== page.spot.name || pass.text !== page.spot.password
        about: lacking ? "This needs a few packages. Run:  " + command
             : page.spot.on ? "On, " + (page.spot.clients === 1 ? "1 device" : (page.spot.clients || "no") + (page.spot.clients ? " devices" : " device yet")) + (page.source ? ". The internet comes from " + page.source : ". This laptop has no internet to share right now")
             : page.spot.station ? "Other devices use this laptop's internet. You stay connected to " + page.spot.station + ". Asks for your password once after each start"
             : "Other devices use this laptop's internet, from a phone or a cable"
        Button { visible: hot.lacking; filled: true; text: "Copy"; onClicked: Quickshell.clipboardText = hot.command }
        Label { visible: page.busy === "hotspot"; text: "…"; color: Theme.fgDim; height: 20 }
        Toggle { visible: !hot.lacking; on: page.spot.on ?? false; enabled: !page.busy; onToggled: on => { page.code = []; page.run("hotspot", "hotspot", ["hotspot", on ? "on" : "off"], "", null) } }
        below: [
            Wrong { card: "hotspot" },
            Column {
                width: parent.width; spacing: 2; visible: !hot.lacking; height: visible ? implicitHeight : 0
                Line { text: "Name"; Field { id: ssid; width: 280; implicitHeight: 30; text: page.spot.name ?? ""; onAccepted: save.clicked() } }
                Line { text: "Password"
                       Button { filled: true; anchors.verticalCenter: pass.verticalCenter; text: pass.hidden ? "Show" : "Hide"; onClicked: pass.hidden = !pass.hidden }
                       Field { id: pass; width: 280; implicitHeight: 30; hidden: true; hint: "Made up for you"; text: page.spot.password ?? ""; onAccepted: save.clicked() } }
                Line { text: "Range or speed"; visible: !page.spot.station   // next to a connection the channel is given
                       Choices { options: [{ value: "auto", text: "Range (2.4 GHz)" }, { value: "a", text: "Speed (5 GHz)" }]; value: page.spot.band === "a" ? "a" : "auto"
                                 onChosen: v => page.run("hotspot", "save", ["hotspot", "set", page.spot.name, v], "", null) } }
                Line { text: ""; visible: hot.changed
                       Button { id: save; filled: true; color: Theme.accent; ink: Theme.onAccent; text: page.busy === "save" ? "…" : page.spot.on ? "Save and restart it" : "Save"
                                onClicked: if (hot.changed) { page.code = []; page.run("hotspot", "save", ["hotspot", "set", ssid.text, page.spot.band ?? "auto"], pass.text === page.spot.password ? "" : pass.text, null) } } }
            },
            Column {
                width: parent.width; spacing: 8; visible: page.spot.on ?? false
                Button { filled: true; text: page.code.length ? "Hide the code" : "Show a code to scan"
                         onClicked: if (page.code.length) page.code = []; else Run.job(["sharing", "hotspot", "code"], "", (ok, text) => page.code = ok ? text.trim().split("\n") : []) }
                Rectangle {   // white with a margin, phones need that
                    id: paper
                    readonly property int unit: 6
                    visible: page.code.length > 0
                    width: (page.code.length + 8) * unit; height: width; color: "#ffffff"
                    Canvas {
                        anchors { fill: parent; margins: 4 * paper.unit }
                        readonly property var rows: page.code
                        onRowsChanged: requestPaint()
                        onPaint: {
                            const c = getContext("2d"); c.reset(); c.fillStyle = "#000000"
                            rows.forEach((row, y) => { for (let x = 0; x < row.length; x++) if (row[x] === "1") c.fillRect(x * paper.unit, y * paper.unit, paper.unit, paper.unit) })
                        }
                    }
                }
                Hint { visible: page.code.length > 0; text: "Point the camera of the phone at it" }
            }
        ]
    }

    // --- phones and cables
    component Link: Column {
        id: link
        required property var modelData
        readonly property string id: modelData.device
        width: parent?.width ?? 0; spacing: 2
        function change(what) { page.run(modelData.kind, link.id, ["link", what, link.id], "", null) }
        Item {
            width: parent.width; height: 40
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Label { text: link.modelData.name || link.id }
                Hint { width: 420; text: page.busy === link.id || link.modelData.working ? "Connecting…" : !link.modelData.plugged ? "Nothing plugged in" : link.modelData.gives ? "Gets its internet from this laptop"
                                       : link.modelData.on ? "Connected" + (link.modelData.address ? ", " + link.modelData.address : "") : "Not used" }
            }
            Toggle { anchors { right: parent.right; verticalCenter: parent.verticalCenter } on: link.modelData.on; enabled: !page.busy && link.modelData.plugged; onToggled: on => link.change(on ? "connect" : "disconnect") }
        }
        Line { text: "Internet"; visible: link.modelData.kind !== "bt" && link.modelData.plugged
               Choices { options: [{ value: false, text: "From there" }, { value: true, text: "Give mine" }]; value: link.modelData.gives; enabled: !page.busy; onChosen: v => link.change(v ? "give" : "take") } }
        Line { text: "Use it"; visible: link.modelData.on && !link.modelData.gives
               Choices { options: [{ value: false, text: "Before Wi-Fi" }, { value: true, text: "Only without Wi-Fi" }]; value: link.modelData.spare; enabled: !page.busy; onChosen: v => link.change(v ? "spare" : "first") } }
    }
    component Links: Setting {
        id: card
        property string kind
        property string how
        readonly property var mine: page.links.filter(l => l.kind === kind)
        about: mine.length ? "" : how
        below: [
            Wrong { card: card.kind },
            Column { width: parent.width; spacing: 10; Repeater { model: card.mine; Link {} } }
        ]
    }
    Links { title: "Phone by USB"; kind: "usb"; words: "tethering tether android iphone mobile data internet cable ethernet adapter"
            how: "Plug the phone in and switch on USB tethering there, under Hotspot and tethering. It then shows up here and connects by itself. An iPhone also needs:  sudo pacman -S usbmuxd" }
    Links { title: "Phone by Bluetooth"; kind: "bt"; words: "tethering tether android iphone mobile data internet pan"
            how: "Pair the phone and switch on Bluetooth tethering there. Slower than USB, but without a cable" }
    Links { title: "Cable"; kind: "cable"; words: "ethernet lan wired share internet"; available: mine.length > 0 }
}
