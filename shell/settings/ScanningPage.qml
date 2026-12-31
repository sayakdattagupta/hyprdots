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
    property var liked: ({ size: "A4", mode: "Color", dpi: 300, source: "", device: "", area: [0, 0, 100, 150] })
    property var glass: null           // the preview: { file, width, height }

    FileView {
        id: file
        path: Quickshell.statePath("scan.json")
        blockLoading: true; printErrors: false
        onLoaded: { try { page.liked = Object.assign({}, page.liked, JSON.parse(text())) } catch (e) {} }
    }
    function like(key: string, value: var): void { liked = Object.assign({}, liked, { [key]: value }); file.setText(JSON.stringify(liked)) }
    // what was liked, if this scanner has it
    readonly property int finest: can?.dpi?.length ? Math.max(...can.dpi) : 0
    function use(key: string, list: var): var { return list.includes(liked[key]) || key === "dpi" && liked.dpi >= 25 && liked.dpi <= finest ? liked[key] : key === "dpi" ? list.reduce((a, b) => Math.abs(b - liked.dpi) < Math.abs(a - liked.dpi) ? b : a, list[0]) : list[0] }
    readonly property var now: can ? { size: use("size", [...can.sizes, ...(can.width ? ["own"] : [])]), mode: use("mode", can.modes), dpi: use("dpi", can.dpi), source: can.sources.length ? use("source", can.sources) : "" } : null

    // the area, never larger than the glass
    readonly property var area: { const w = can?.width || 210, h = can?.height || 297, a = liked.area; const x = Math.min(a[2], w), y = Math.min(a[3], h); return [Math.min(a[0], w - x), Math.min(a[1], h - y), x, y] }
    readonly property bool scanning: scanner.running || previewer.running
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
        device = id; can = null; glass = null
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
    Process {
        id: previewer
        property string wrong: ""
        stdout: SplitParser { onRead: line => { const m = line.match(/^progress (\d+)/); if (m) page.progress = m[1] + "%"; else if (line.startsWith("preview ")) page.glass = JSON.parse(line.slice(8)) } }
        stderr: SplitParser { onRead: line => previewer.wrong = line }
        onExited: code => { page.progress = ""; if (code !== 0) page.error = wrong }
    }
    function preview(): void {
        if (scanning || !device) return
        error = ""; previewer.wrong = ""; progress = "…"
        previewer.command = [Run.root + "/bin/scan", "preview", device]
        previewer.running = true
    }
    function setDpi(text: string): bool {
        const n = Number(text)
        if (!(n >= 25 && n <= finest)) { error = "Between 25 and " + finest + " dpi"; return false }
        error = ""; like("dpi", Math.round(n)); return true
    }
    function scan(): void {
        if (scanning || !now) return
        error = ""; saved = ""; scanner.wrong = ""; progress = "…"
        scanner.command = [Run.root + "/bin/scan", "page", device, String(now.dpi), now.mode, now.size === "own" ? area.join(",") : now.size, ...(now.source ? [now.source] : [])]
        scanner.running = true
    }

    Timer { interval: 5000; repeat: true; running: page.visible && main.lacking; onTriggered: page.look() }   // it notices by itself when the installation is through

    component Hint: Label { width: parent?.width ?? 0; wrapMode: Text.Wrap; color: Theme.fgDim; font.pixelSize: Theme.smallPx }
    component Line: Item {
        property string text
        default property alias inside: side.data
        width: parent?.width ?? 0; height: 34
        Label { text: parent.text; height: parent.height; color: Theme.fgDim }
        Row { id: side; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8 }
    }

    Setting {
        id: main
        readonly property bool lacking: /not installed/.test(page.error)
        title: page.devices.find(d => d.id === page.device)?.title ?? "Scanner"; words: "scan scanner area select preview dpi resolution document pdf photo copy paper"
        about: lacking ? "Not installed"
             : page.looking ? "Searching…" : page.devices.length ? (page.can || page.error ? "" : "Connecting…")
             : "No scanner found"
        tip: "The scanner has to be on and in the same network. The firewall hides it on public networks"
        Button { visible: main.lacking; filled: true; color: Theme.accent; ink: Theme.onAccent; text: "Install"; onClicked: Run.task([Run.root + "/bin/printing", "install"]) }
        Button { filled: true; enabled: !page.looking && !page.scanning; text: page.looking ? "…" : "Refresh"; onClicked: page.look() }
        below: [
            Pick { visible: page.devices.length > 1; width: Math.min(460, parent.width); label: "Scanner"; options: page.devices.map(d => ({ value: d.id, text: d.title + (d.where === "USB" ? " (USB)" : "") })); value: page.device
                   onChosen: v => { page.like("device", page.devices.find(d => d.id === v).title); page.choose(v) } },
            Column {
                width: parent.width; visible: page.can !== null; height: visible ? implicitHeight : 0
                Line { text: "Paper"; Choices { options: [...(page.can?.sizes ?? []), ...(page.can?.width ? ["own"] : [])].map(v => ({ value: v, text: ({ photo: "10 x 15", all: "Full area", own: "Select" })[v] ?? v })); value: page.now?.size; onChosen: v => page.like("size", v) } }
                Column {
                    visible: page.now?.size === "own"; width: parent.width; height: visible ? implicitHeight : 0; spacing: 8; bottomPadding: 8
                    ScanArea {
                        anchors.right: parent.right
                        glassWidth: page.can?.width || 210; glassHeight: page.can?.height || 297; area: page.area; picture: page.glass?.file ?? ""
                        onChanged: a => page.like("area", a)
                    }
                    Row {
                        anchors.right: parent.right; spacing: 12
                        Label { height: 28; color: Theme.fgDim; text: Math.round(page.area[2]) + " x " + Math.round(page.area[3]) + " mm" }
                        Button { filled: true; enabled: !page.scanning && !page.working; text: previewer.running ? page.progress : page.glass ? "Preview again" : "Preview"; onClicked: page.preview() }
                    }
                }
                Line { text: "Colour"; Choices { options: (page.can?.modes ?? []).map(v => ({ value: v, text: ({ Color: "Colour", Gray: "Grey", Lineart: "Black and white" })[v] ?? v })); value: page.now?.mode; onChosen: v => page.like("mode", v) } }
                Line { text: "Resolution"; Choices { options: [...new Set([...(page.can?.dpi ?? []), ...(page.now ? [page.now.dpi] : [])])].sort((a, b) => a - b).map(v => ({ value: v, text: String(v) })); value: page.now?.dpi; onChosen: v => page.like("dpi", v) }
                       Field { width: 62; implicitHeight: 28; hint: "dpi"; validator: IntValidator { bottom: 1; top: 9999 } onAccepted: t => { if (t && page.setDpi(t)) text = "" } } }
                Line { text: "Source"; visible: (page.can?.sources ?? []).length > 1; Choices { options: (page.can?.sources ?? []).map(v => ({ value: v, text: ({ Flatbed: "Glass", ADF: "Feeder", "ADF Duplex": "Feeder, both sides" })[v] ?? v })); value: page.now?.source; onChosen: v => page.like("source", v) } }
                Item { width: 1; height: 8 }
                Row {
                    spacing: 12
                    Button { filled: true; color: Theme.accent; ink: Theme.onAccent; enabled: !page.scanning && !page.working && page.now !== null; text: scanner.running ? "Scanning…" : page.pages.length ? "Scan next page" : "Scan"; onClicked: page.scan() }
                    Button { visible: page.scanning; filled: true; text: "Stop"; onClicked: { scanner.running = false; previewer.running = false } }
                    Label { visible: scanner.running; height: 28; text: page.progress; color: Theme.fgDim }
                }
            },
            Hint { visible: text !== "" && !main.lacking; text: page.error; color: Theme.urgent }
        ]
    }
    Setting {
        title: page.pages.length === 1 ? "1 page" : page.pages.length + " pages"; words: "scan save pdf picture"; available: page.pages.length > 0
        Button { filled: true; enabled: !page.working && !page.scanning; text: "Discard"; onClicked: page.run(["clear"], null) }
        below: [
            Flow {
                width: parent.width; spacing: 12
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
                            enabled: !page.working && !page.scanning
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
                Button { id: asPdf; anchors.verticalCenter: title.verticalCenter; filled: true; color: Theme.accent; ink: Theme.onAccent; enabled: !page.working && !page.scanning; text: page.working ? "…" : "Save as PDF"; onClicked: page.run(["save", "pdf", title.text], text => { page.saved = text; title.text = "" }) }
                Button { anchors.verticalCenter: title.verticalCenter; filled: true; enabled: !page.working && !page.scanning; text: page.pages.length > 1 ? "Save as images" : "Save as image"; onClicked: page.run(["save", "png", title.text], text => { page.saved = text; title.text = "" }) }
            }
        ]
    }
    Setting {
        title: "Saved"; available: page.saved !== ""; about: page.saved.replace(/^\/home\/[^\/]+/, "~")
        Button { filled: true; text: "Open"; onClicked: Run.script("open", page.saved) }
        Button { filled: true; text: "Folder"; onClicked: Run.script("open", page.saved.replace(/\/[^\/]*$/, "")) }
    }
}
