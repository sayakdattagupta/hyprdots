import QtQuick
import Quickshell
import qs.common

// printers: find, add, options and what is waiting. bin/printing does the work
Page {
    id: page
    name: "Printing"
    property var s: ({})
    property var near: []
    property bool looking: false
    property bool looked: false
    property string busy: ""
    property var errors: ({})
    property string said: ""
    property string open: ""           // the printer whose options are shown
    property string sure: ""           // asked once before removing
    readonly property var printers: s.printers ?? []
    readonly property bool lacking: s.ready === false

    function load(): void { Run.job(["printing", "json"], "", (ok, text) => { if (ok) try { s = JSON.parse(text) } catch (e) {} }) }
    function look(): void {
        if (looking || lacking) return
        looking = true
        Run.job(["printing", "find"], "", (ok, text) => { looking = false; looked = true; if (ok) try { near = JSON.parse(text) } catch (e) {} })
    }
    function run(card: string, what: string, words: var, then: var): void {
        if (busy) return
        busy = what; said = ""; errors = Object.assign({}, errors, { [card]: "" })
        Run.job(["printing", ...words], "", (ok, text) => {
            busy = ""
            if (!ok) errors = Object.assign({}, errors, { [card]: text.trim() })
            else if (then) then(text.trim())
            load()
        })
    }
    onVisibleChanged: if (visible) { load(); if (!looked && s.ready) look() } else { open = ""; sure = "" }
    onSChanged: if (visible && s.ready && !looked) look()
    Component.onCompleted: if (visible) load()
    Timer { interval: page.printers.some(p => p.jobs.length) ? 2000 : 6000; repeat: true; running: page.visible; onTriggered: if (!page.busy) page.load() }

    component Hint: Label { width: parent?.width ?? 0; wrapMode: Text.Wrap; color: Theme.fgDim; font.pixelSize: Theme.smallPx }
    component Wrong: Hint { property string card; visible: text !== ""; text: page.errors[card] ?? ""; color: Theme.urgent }

    Setting {
        title: "Printing is not installed yet"; words: "printer cups"; available: page.lacking
        about: "It needs " + (page.s.missing ?? []).join(", ") + ". This opens a terminal that installs them and asks for your password"
        Button { filled: true; color: Theme.accent; ink: Theme.onAccent; text: "Install"; onClicked: Run.terminal([Run.root + "/bin/printing", "install"], "") }
    }
    Repeater {
        model: page.printers.map(p => p.name)   // names, so an open list survives when something else changes
        Setting {
            id: card
            required property string modelData
            readonly property var p: page.printers.find(o => o.name === modelData) ?? ({ jobs: [], options: [] })
            readonly property bool opened: page.open === modelData
            title: p.title ?? ""; words: "printer paper colour duplex quality ink job queue default"
            about: [p.state === "stopped" ? "Paused" : p.state === "printing" ? "Printing" : "Ready", p.alert, p.default && page.printers.length > 1 ? "used unless you choose another" : ""].filter(t => t).join(".  ")
            Button { visible: card.p.state === "stopped"; filled: true; text: "Continue"; onClicked: page.run(card.modelData, "resume", ["resume", card.modelData], null) }
            Button { filled: true; text: page.busy === "test " + card.modelData ? "…" : page.sure === "test " + card.modelData ? "Print one page?" : "Test page"   // paper and ink: asked once more
                     onClicked: { if (page.sure !== "test " + card.modelData) { page.sure = "test " + card.modelData; return } page.sure = ""; page.run(card.modelData, "test " + card.modelData, ["test", card.modelData], text => page.said = card.modelData + "\n" + text) } }
            Button { filled: true; text: card.opened ? "Close" : "Options"; onClicked: { page.sure = ""; page.open = card.opened ? "" : card.modelData } }
            below: [
                Wrong { card: card.modelData },
                Hint { visible: page.said.startsWith(card.modelData + "\n"); text: page.said.split("\n")[1] ?? "" },
                Column {
                    width: parent.width; visible: card.p.jobs.length > 0
                    Repeater {
                        model: card.p.jobs
                        Item {
                            id: job
                            required property var modelData
                            width: parent.width; height: 32
                            Label { width: parent.width - 100; height: parent.height; text: modelData.title; elide: Text.ElideMiddle }
                            Button { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: "Cancel"; ink: Theme.fgDim; onClicked: page.run(card.modelData, "cancel", ["cancel", job.modelData.id], null) }
                        }
                    }
                },
                Column {
                    width: Math.min(parent.width, 460); spacing: 6; visible: card.opened; height: visible ? implicitHeight : 0
                    Hint { text: "What programs start with. You can still change it for each print" }
                    Repeater {
                        model: card.opened ? card.p.options.length : 0
                        Pick {
                            required property int index
                            readonly property var o: card.p.options[index] ?? ({ values: [] })
                            label: o.name ?? ""; options: o.values; value: o.now
                            onChosen: v => page.run(card.modelData, "set", ["set", card.modelData, o.key, v], null)
                        }
                    }
                    Row {
                        spacing: 8; topPadding: 4
                        Button { visible: !card.p.default; filled: true; text: "Use as default"; onClicked: page.run(card.modelData, "default", ["default", card.modelData], null) }
                        Button { filled: true; ink: Theme.urgent; text: page.sure === card.modelData ? "Really?" : "Remove"
                                 onClicked: if (page.sure !== card.modelData) page.sure = card.modelData; else page.run(card.modelData, "remove", ["remove", card.modelData], () => { page.open = ""; page.look() }) }
                    }
                }
            ]
        }
    }
    Setting {
        id: more
        title: page.printers.length ? "Add another printer" : "Add a printer"; words: "find search network usb wifi airprint ipp"; available: page.s.ready ?? false
        readonly property var fresh: page.near.filter(n => !n.added)
        about: page.looking ? "Looking on the network and on USB…" : fresh.length ? "Found nearby" : page.near.length ? "Everything nearby is added already"
             : "Nothing found. The printer has to be switched on and in the same network. On networks marked as Public the firewall hides it, see Network"
        Button { filled: true; enabled: !page.looking; text: page.looking ? "…" : "Look again"; onClicked: page.look() }
        below: [
            Wrong { card: "add" },
            Column {
                width: parent.width
                Repeater {
                    model: more.fresh
                    Item {
                        id: found
                        required property var modelData
                        width: parent.width; height: 36
                        Label { height: parent.height; text: found.modelData.title }
                        Row {
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 12
                            Label { height: 28; text: found.modelData.where === "USB" ? "USB" : "Network"; color: Theme.fgDim }
                            Button { filled: true; color: Theme.accent; ink: Theme.onAccent; enabled: !page.busy; text: page.busy === "add " + found.modelData.address ? "Setting it up…" : "Add"
                                     onClicked: page.run("add", "add " + found.modelData.address, ["add", found.modelData.address, found.modelData.title], () => { page.near = page.near.map(n => n.address === found.modelData.address ? Object.assign({}, n, { added: true }) : n) }) }
                        }
                    }
                }
            },
            Row {
                spacing: 8
                Field { id: address; width: 300; hint: "or its address, 192.168.1.20"; onAccepted: byHand.clicked() }
                Button { id: byHand; filled: true; anchors.verticalCenter: address.verticalCenter; enabled: !page.busy; text: page.busy === "add by hand" ? "…" : "Add"
                         onClicked: { const t = address.text.trim(); if (t) page.run("add", "add by hand", ["add", t], () => { address.text = ""; page.look() }) } }
            }
        ]
    }
}
