import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// scanning: page after page, then all of it as one PDF or as pictures. bin/scan does the work
Page {
    id: page
    name: "Scanning"
    property var devices: []
    property bool looking: false
    property bool looked: false
    property string device: ""
    property var can: null             // what this scanner offers
    property var pages: []
    property string error: ""
    property string saved: ""          // the file that was written last
    property string progress: ""
    property bool working: false       // saving, turning and so on
    property var liked: ({ size: "A4", mode: "Color", dpi: 300, source: "", device: "" })

    FileView {
        id: file
        path: Quickshell.statePath("scan.json")
        blockLoading: true; printErrors: false
        onLoaded: { try { page.liked = Object.assign({}, page.liked, JSON.parse(text())) } catch (e) {} }
    }
    function like(key: string, value: var): void { liked = Object.assign({}, liked, { [key]: value }); file.setText(JSON.stringify(liked)) }
    // what was liked, if this scanner has it
    function use(key: string, list: var): var { return list.includes(liked[key]) ? liked[key] : key === "dpi" ? list.reduce((a, b) => Math.abs(b - liked.dpi) < Math.abs(a - liked.dpi) ? b : a, list[0]) : list[0] }
    readonly property var now: can ? { size: use("size", can.sizes), mode: use("mode", can.modes), dpi: use("dpi", can.dpi), source: can.sources.length ? use("source", can.sources) : "" } : null

    onVisibleChanged: if (visible) begin()
    Component.onCompleted: if (visible) begin()
    function begin(): void { load(); if (!looked) look() }
    function load(): void { Run.job(["scan", "pages"], "", (ok, text) => { if (ok) pages = JSON.parse(text) }) }
    function look(): void {
        if (looking) return
        looking = true; if (!main.lacking) error = ""
        Run.job(["scan", "devices"], "", (ok, text) => {
            looking = false; looked = true; error = ""
            if (!ok) { error = text.trim(); devices = []; device = ""; can = null; return }
            devices = JSON.parse(text)
            choose((devices.find(d => d.title === liked.device) ?? devices[0])?.id ?? "")
        })
    }
    function choose(id: string): void {
        device = id; can = null
        if (id) Run.job(["scan", "options", id], "", (ok, text) => { if (id !== device) return; if (ok) can = JSON.parse(text); else error = text.trim() })
    }
    function run(words: var, then: var): void {
        if (working) return
        working = true; error = ""
        Run.job(["scan", ...words], "", (ok, text) => { working = false; if (!ok) error = text.trim(); else if (then) then(text.trim()); load() })
    }
    Process {
        id: scanner
        property string wrong: ""
        stdout: SplitParser { onRead: line => { const m = line.match(/^(progress|sheets) (\d+)/); if (m) page.progress = m[1] === "progress" ? m[2] + "%" : "page " + m[2] } }
        stderr: SplitParser { onRead: line => scanner.wrong = line }
        onExited: code => { page.progress = ""; if (code !== 0) page.error = wrong; page.load() }
    }
    function scan(): void {
        if (scanner.running || !now) return
        error = ""; saved = ""; scanner.wrong = ""; progress = "…"
        scanner.command = [Run.root + "/bin/scan", "page", device, String(now.dpi), now.mode, now.size, ...(now.source ? [now.source] : [])]
        scanner.running = true
    }

    Timer { interval: 5000; repeat: true; running: page.visible && main.lacking; onTriggered: page.look() }   // it notices by itself when the installation is through

    component Hint: Label { width: parent?.width ?? 0; wrapMode: Text.Wrap; color: Theme.fgDim; font.pixelSize: Theme.smallPx }
    component Line: Item {
        property string text
        default property alias inside: side.data
        width: parent?.width ?? 0; height: 36
        Label { text: parent.text; height: parent.height; color: Theme.fgDim }
        Row { id: side; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8 }
    }

    Setting {
        id: main
        readonly property bool lacking: /not installed/.test(page.error)
        title: page.devices.find(d => d.id === page.device)?.title ?? "Scanner"; words: "scan scanner document pdf photo copy paper"
        about: lacking ? "Scanning is not installed yet. This opens a terminal that installs it together with printing, and asks for your password"
             : page.looking ? "Looking on the network and on USB…" : page.devices.length ? (page.can ? "Ready" : page.error ? "" : "Asking what it can do…")
             : "No scanner found. It has to be switched on and in the same network. On networks marked as Public the firewall hides it, see Network"
        Button { visible: main.lacking; filled: true; color: Theme.accent; ink: Theme.onAccent; text: "Install"; onClicked: Run.terminal([Run.root + "/bin/printing", "install"], "") }
        Button { filled: true; enabled: !page.looking && !scanner.running; text: page.looking ? "…" : "Look again"; onClicked: page.look() }
        below: [
            Pick { visible: page.devices.length > 1; width: Math.min(460, parent.width); label: "Scanner"; options: page.devices.map(d => ({ value: d.id, text: d.title + (d.where === "USB" ? " (USB)" : "") })); value: page.device
                   onChosen: v => { page.like("device", page.devices.find(d => d.id === v).title); page.choose(v) } },
            Column {
                width: parent.width; visible: page.can !== null; height: visible ? implicitHeight : 0
                Line { text: "Paper"; Choices { options: (page.can?.sizes ?? []).map(v => ({ value: v, text: ({ photo: "10 x 15", all: "All of the glass" })[v] ?? v })); value: page.now?.size; onChosen: v => page.like("size", v) } }
                Line { text: "Colour"; Choices { options: (page.can?.modes ?? []).map(v => ({ value: v, text: ({ Color: "Colour", Gray: "Grey", Lineart: "Black and white" })[v] ?? v })); value: page.now?.mode; onChosen: v => page.like("mode", v) } }
                Line { text: "Sharpness"; Choices { options: (page.can?.dpi ?? []).map(v => ({ value: v, text: String(v) })); value: page.now?.dpi; onChosen: v => page.like("dpi", v) } }
                Line { text: "From"; visible: (page.can?.sources ?? []).length > 1; Choices { options: (page.can?.sources ?? []).map(v => ({ value: v, text: ({ Flatbed: "Glass", ADF: "Feeder", "ADF Duplex": "Feeder, both sides" })[v] ?? v })); value: page.now?.source; onChosen: v => page.like("source", v) } }
                Hint { text: "200 is enough for text, 300 looks better, 600 is for photos and takes longer" }
                Item { width: 1; height: 8 }
                Row {
                    spacing: 12
                    Button { filled: true; color: Theme.accent; ink: Theme.onAccent; enabled: !scanner.running && !page.working && page.now !== null; text: scanner.running ? "Scanning…" : page.pages.length ? "Scan the next page" : "Scan"; onClicked: page.scan() }
                    Button { visible: scanner.running; filled: true; text: "Stop"; onClicked: scanner.running = false }
                    Label { visible: scanner.running; height: 28; text: page.progress; color: Theme.fgDim }
                }
            },
            Hint { visible: text !== "" && !main.lacking; text: page.error; color: Theme.urgent }
        ]
    }
    Setting {
        title: page.pages.length === 1 ? "1 page" : page.pages.length + " pages"; words: "scan save pdf picture"; available: page.pages.length > 0
        about: "Not saved yet"
        Button { filled: true; enabled: !page.working && !scanner.running; text: "Start over"; onClicked: page.run(["clear"], null) }
        below: [
            Flow {
                width: parent.width; spacing: 10
                Repeater {
                    model: page.pages
                    Rectangle {
                        id: sheet
                        required property var modelData
                        required property int index
                        width: 166; height: 232; color: Theme.alpha(Theme.overlay, 0.35)
                        Image { anchors { top: parent.top; left: parent.left; right: parent.right; margins: 6 } height: 190; source: "file://" + sheet.modelData.small; fillMode: Image.PreserveAspectFit; asynchronous: true; sourceSize: Qt.size(332, 380) }
                        Row {
                            anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 2 }
                            enabled: !page.working && !scanner.running
                            Button { width: 34; text: "‹"; enabled: sheet.index > 0; onClicked: page.run(["move", String(sheet.index + 1), "up"], null) }
                            Button { width: 34; text: "↻"; onClicked: page.run(["turn", String(sheet.index + 1)], null) }
                            Button { width: 34; text: Theme.ic.close || "x"; ink: Theme.fgDim; onClicked: page.run(["drop", String(sheet.index + 1)], null) }
                            Button { width: 34; text: "›"; enabled: sheet.index < page.pages.length - 1; onClicked: page.run(["move", String(sheet.index + 1), "down"], null) }
                        }
                    }
                }
            },
            Row {
                spacing: 8
                Field { id: title; width: 280; hint: "Scan " + Qt.formatDate(new Date(), "yyyy-MM-dd"); onAccepted: asPdf.clicked() }
                Button { id: asPdf; anchors.verticalCenter: title.verticalCenter; filled: true; color: Theme.accent; ink: Theme.onAccent; enabled: !page.working && !scanner.running; text: page.working ? "…" : "Save as PDF"; onClicked: page.run(["save", "pdf", title.text], text => { page.saved = text; title.text = "" }) }
                Button { anchors.verticalCenter: title.verticalCenter; filled: true; enabled: !page.working && !scanner.running; text: page.pages.length > 1 ? "As pictures" : "As a picture"; onClicked: page.run(["save", "png", title.text], text => { page.saved = text; title.text = "" }) }
            }
        ]
    }
    Setting {
        title: "Saved"; available: page.saved !== ""; about: page.saved.replace(/^\/home\/[^\/]+/, "~")
        Button { filled: true; text: "Open"; onClicked: Run.script("open", page.saved) }
        Button { filled: true; text: "Folder"; onClicked: Run.script("open", page.saved.replace(/\/[^\/]*$/, "")) }
    }
}
